//go:build linux && !android

package xrayengine

import (
	"context"
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/tls"
	"crypto/x509"
	"crypto/x509/pkix"
	"math/big"
	"net"
	"net/netip"
	"syscall"
	"testing"
	"time"

	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/transport/internet"
)

// Lab check on loopback: with TUN on, the egress dialer wraps the
// physically-bound socket in Decoy222, so the first ClientHello on
// the wire (what a middlebox sees) carries the decoy SNI, not the
// real one. The full namespace DPI lab (decoy dies before the
// server, real SNI arrives) lives upstream in patterniha/Xray-core
// transport/internet/decoy/lab_linux_test.go, gated on root +
// iproute2 + iptables.
func TestDecoyLabSendsDecoySniFirst(t *testing.T) {
	key, err := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	tmpl := &x509.Certificate{
		SerialNumber: big.NewInt(1),
		Subject:      pkix.Name{CommonName: "lab"},
		NotBefore:    time.Now().Add(-time.Hour),
		NotAfter:     time.Now().Add(time.Hour),
	}
	der, err := x509.CreateCertificate(rand.Reader, tmpl, tmpl, &key.PublicKey, key)
	if err != nil {
		t.Fatal(err)
	}
	names := make(chan string, 1)
	ln, err := tls.Listen("tcp", "127.0.0.1:0", &tls.Config{
		GetCertificate: func(h *tls.ClientHelloInfo) (*tls.Certificate, error) {
			names <- h.ServerName
			return &tls.Certificate{Certificate: [][]byte{der}, PrivateKey: key}, nil
		},
	})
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
			go func() { _ = c.(*tls.Conn).Handshake(); c.Close() }()
		}
	}()
	addr := ln.Addr().(*net.TCPAddr)
	d := &egressDialer{
		delegate: &fakeDelegate{},
		tunOn:    func() bool { return true },
		lookup: func(context.Context, string) ([]netip.Addr, error) {
			return []netip.Addr{netip.MustParseAddr("127.0.0.1")}, nil
		},
		control: func(string, string, syscall.RawConn) error { return nil },
	}
	conn, err := d.Dial(context.Background(), nil,
		xnet.TCPDestination(xnet.ParseAddress("server.example"), xnet.Port(addr.Port)),
		&internet.SocketConfig{DialMode: "Decoy222.5.decoy.example.com"})
	if err != nil {
		t.Fatal(err)
	}
	defer conn.Close()
	client := tls.Client(conn, &tls.Config{ServerName: "real.example.org", InsecureSkipVerify: true}) //nolint:gosec // lab only
	_ = client.SetDeadline(time.Now().Add(3 * time.Second))
	_ = client.Handshake()
	select {
	case got := <-names:
		if got != "decoy.example.com" {
			t.Fatalf("first ClientHello SNI = %q, want decoy.example.com", got)
		}
	case <-time.After(3 * time.Second):
		t.Fatal("server saw no ClientHello")
	}
}
