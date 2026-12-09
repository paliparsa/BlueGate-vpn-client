package tunservice

import (
	"context"
	"errors"
	"net"
	"net/netip"
	"sync/atomic"
	"testing"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tun"
)

// A refused flow's SYN retransmissions (same 4-tuple) must not dial the
// core again; a new attempt (new source port) still does.
func TestRefusedFlowRetransmissionsDoNotRedial(t *testing.T) {
	var dials atomic.Int32
	ctx, cancel := context.WithCancel(context.Background())
	t.Cleanup(cancel)
	s := &session{
		dns: tun.NewDesktopFakeDNS(),
		dial: func(context.Context, string) (net.Conn, error) {
			dials.Add(1)
			return nil, errors.New("no such host")
		},
		ctx: ctx, cancel: cancel,
	}
	reply, err := s.dns.Answer(dnsQuery(t, "gone.example."))
	if err != nil {
		t.Fatal(err)
	}
	dst := netip.AddrPortFrom(lastA(t, reply), 80)
	src := netip.MustParseAddrPort("198.18.0.1:51000")
	for i := 0; i < 5; i++ {
		f := newFlow()
		go s.forward(src, dst, f.accept, f.refuse)
		select {
		case <-f.refused:
		case <-f.accepted:
			t.Fatal("accepted")
		case <-time.After(5 * time.Second):
			t.Fatal("no answer")
		}
	}
	if got := dials.Load(); got != 1 {
		t.Fatalf("core dialed %d times for one refused flow, want 1", got)
	}
	// A new source port is a new attempt and dials again.
	f := newFlow()
	go s.forward(netip.MustParseAddrPort("198.18.0.1:51001"), dst, f.accept, f.refuse)
	select {
	case <-f.refused:
	case <-time.After(5 * time.Second):
		t.Fatal("no answer")
	}
	if got := dials.Load(); got != 2 {
		t.Fatalf("core dialed %d times after a new attempt, want 2", got)
	}
}
