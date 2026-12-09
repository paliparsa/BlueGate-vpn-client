package egress

import (
	"context"
	"errors"
	"net"
	"net/netip"
	"testing"

	"golang.org/x/net/dns/dnsmessage"
)

func TestTunDNSNeverSelected(t *testing.T) {
	servers := []netip.AddrPort{
		netip.MustParseAddrPort("198.18.0.2:53"),
		netip.MustParseAddrPort("[fdfe:dcba:9876::2]:53"),
		netip.MustParseAddrPort("192.168.1.1:53"),
	}
	got := filterDNSServers(append([]netip.AddrPort(nil), servers...))
	if len(got) != 1 || got[0].Addr().String() != "192.168.1.1" {
		t.Fatalf("filtered %v", got)
	}
	// The system config asks for the TUN's IPv6 DNS; the dial must go
	// to the physical server, on an IPv4 socket.
	server, ok := selectDNSServer("[fdfe:dcba:9876::2]:53", got)
	if !ok || server.Addr().String() != "192.168.1.1" {
		t.Fatalf("selected %v %t", server, ok)
	}
	if n := familyNetwork("udp", server); n != "udp4" {
		t.Fatalf("network %s", n)
	}
	if n := familyNetwork("tcp6", netip.MustParseAddrPort("[2001:db8::53]:53")); n != "tcp6" {
		t.Fatalf("network %s", n)
	}
}

// fakeExchange answers like a physical DNS server and records which
// server was asked.
func fakeExchange(t *testing.T, asked *[]netip.AddrPort) {
	t.Helper()
	old := exchangeDNS
	t.Cleanup(func() { exchangeDNS = old })
	exchangeDNS = func(_ context.Context, server netip.AddrPort, packed []byte, _ bool) ([]byte, error) {
		*asked = append(*asked, server)
		var p dnsmessage.Parser
		header, err := p.Start(packed)
		if err != nil {
			return nil, err
		}
		questions, err := p.AllQuestions()
		if err != nil || len(questions) == 0 {
			return nil, err
		}
		q := questions[0]
		resp := dnsmessage.Message{
			Header:    dnsmessage.Header{ID: header.ID, Response: true, RecursionAvailable: true},
			Questions: questions,
		}
		name := q.Name.String()
		switch {
		case len(name) > 9 && name[len(name)-9:] == ".invalid.":
			resp.Header.RCode = dnsmessage.RCodeNameError
		case q.Type == dnsmessage.TypeA:
			resp.Answers = []dnsmessage.Resource{{
				Header: dnsmessage.ResourceHeader{Name: q.Name, Type: dnsmessage.TypeA, Class: dnsmessage.ClassINET, TTL: 60},
				Body:   &dnsmessage.AResource{A: [4]byte{192, 0, 2, 7}},
			}}
		}
		return resp.Pack()
	}
}

func TestLookupPhysicalAsksPhysicalServerOnly(t *testing.T) {
	server := netip.MustParseAddrPort("192.168.1.1:53")
	var asked []netip.AddrPort
	fakeExchange(t, &asked)
	servers := []netip.AddrPort{
		netip.MustParseAddrPort("[fdfe:dcba:9876::2]:53"),
		server,
	}
	addrs, err := lookupPhysical(context.Background(), "example.com", servers)
	if err != nil {
		t.Fatal(err)
	}
	if len(addrs) != 1 || addrs[0].String() != "192.0.2.7" {
		t.Fatalf("addrs %v", addrs)
	}
	_, err = lookupPhysical(context.Background(), "nope.invalid", servers)
	var dnsErr *net.DNSError
	if !errors.As(err, &dnsErr) || !dnsErr.IsNotFound {
		t.Fatalf("err %v", err)
	}
	for _, a := range asked {
		if a != server {
			t.Fatalf("asked %v, want only physical %v", asked, server)
		}
	}
	if dnsErr.Server != server.String() {
		t.Fatalf("NXDOMAIN server %q, want physical %q", dnsErr.Server, server)
	}
}
