package desktop

import (
	"context"
	"errors"
	"net"
	"testing"
	"time"
)

// The health probe passes only when DNS answers and TCP to the answered
// address connects; either failing is an error, so TunOn is not declared
// on a blackholed TUN.
func TestTunHealthProbe(t *testing.T) {
	tcpLn, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer tcpLn.Close()
	go func() {
		for {
			c, err := tcpLn.Accept()
			if err != nil {
				return
			}
			c.Close()
		}
	}()
	port := tcpLn.Addr().(*net.TCPAddr).Port
	oldDNS := tunDNSQuery
	defer func() { tunDNSQuery = oldDNS }()
	tunDNSQuery = func(context.Context, string, string, string) (string, error) {
		return "127.0.0.1", nil
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if err := tunHealthProbe(ctx, "198.18.0.2:53", "", "example.com", port); err != nil {
		t.Fatalf("healthy probe failed: %v", err)
	}
	if err := tunHealthProbe(ctx, "198.18.0.2:53", "", "example.com", 1); err == nil {
		t.Fatal("probe passed with TCP refused")
	}
	tunDNSQuery = func(context.Context, string, string, string) (string, error) {
		return "", errors.New("no answer")
	}
	if err := tunHealthProbe(ctx, "198.18.0.2:53", "", "example.com", port); err == nil {
		t.Fatal("probe passed with DNS unreachable")
	}
	resp := append(dnsQuery(1, "example.com"), 0xC0, 0x0C, 0, 1, 0, 1, 0, 0, 0, 60, 0, 4, 198, 18, 0, 9)
	resp[2], resp[3] = 0x81, 0x80
	resp[6], resp[7] = 0, 1
	if got, err := dnsAnswerA(resp); err != nil || got != "198.18.0.9" {
		t.Fatalf("dnsAnswerA = %q, %v", got, err)
	}
}
