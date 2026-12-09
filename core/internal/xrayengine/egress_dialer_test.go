//go:build windows || darwin || (linux && !android)

package xrayengine

import (
	"context"
	"errors"
	"io"
	"net"
	"net/netip"
	"strconv"
	"syscall"
	"testing"
	"time"

	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/transport/internet"
)

type fakeDelegate struct{ called bool }

func (f *fakeDelegate) Dial(context.Context, xnet.Address, xnet.Destination, *internet.SocketConfig) (net.Conn, error) {
	f.called = true
	return nil, errors.New("delegate")
}
func (f *fakeDelegate) DestIpAddress() net.IP { return nil }

// TUN off: the default dialer runs unchanged.
func TestEgressDialerDelegatesWithoutTun(t *testing.T) {
	delegate := &fakeDelegate{}
	d := &egressDialer{delegate: delegate, tunOn: func() bool { return false }}
	_, err := d.Dial(context.Background(), nil, xnet.TCPDestination(xnet.ParseAddress("example.com"), 443), nil)
	if !delegate.called || err == nil || err.Error() != "delegate" {
		t.Fatalf("delegate called=%v err=%v", delegate.called, err)
	}
}

// TUN on: the name is resolved by the physical lookup and the socket
// control binds for the resolved address, for TCP and UDP.
func TestEgressDialerBindsResolvedAddress(t *testing.T) {
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer ln.Close()
	go func() {
		for {
			c, err := ln.Accept()
			if err != nil {
				return
			}
			go io.Copy(c, c)
		}
	}()
	port := ln.Addr().(*net.TCPAddr).Port

	var bound []string
	d := &egressDialer{
		delegate: &fakeDelegate{},
		tunOn:    func() bool { return true },
		lookup: func(_ context.Context, host string) ([]netip.Addr, error) {
			if host != "server.example" {
				t.Errorf("lookup host %q", host)
			}
			return []netip.Addr{netip.MustParseAddr("127.0.0.1")}, nil
		},
		control: func(_, address string, _ syscall.RawConn) error {
			bound = append(bound, address)
			return nil
		},
	}
	conn, err := d.Dial(context.Background(), nil, xnet.TCPDestination(xnet.ParseAddress("server.example"), xnet.Port(port)), &internet.SocketConfig{TcpUserTimeout: 5000})
	if err != nil {
		t.Fatal(err)
	}
	conn.Close()
	if len(bound) != 1 || bound[0] != net.JoinHostPort("127.0.0.1", strconv.Itoa(port)) {
		t.Fatalf("bound %v", bound)
	}

	udp, err := d.Dial(context.Background(), nil, xnet.UDPDestination(xnet.ParseAddress("server.example"), 53), nil)
	if err != nil {
		t.Fatal(err)
	}
	udp.Close()
	if len(bound) != 2 || bound[1] != "127.0.0.1:53" {
		t.Fatalf("bound %v", bound)
	}
}

// TUN on and the bind fails: the dial fails, never an unbound socket.
func TestEgressDialerFailClosed(t *testing.T) {
	d := &egressDialer{
		delegate: &fakeDelegate{},
		tunOn:    func() bool { return true },
		lookup: func(context.Context, string) ([]netip.Addr, error) {
			return []netip.Addr{netip.MustParseAddr("203.0.113.1")}, nil
		},
		control: func(string, string, syscall.RawConn) error {
			return errors.New("no network outside the TUN adapter")
		},
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if _, err := d.Dial(ctx, nil, xnet.TCPDestination(xnet.ParseAddress("server.example"), 443), nil); err == nil {
		t.Fatal("dial succeeded despite the failed bind")
	}
}
