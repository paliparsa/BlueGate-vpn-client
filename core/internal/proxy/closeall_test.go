package proxy

import (
	"context"
	"io"
	"net"
	"testing"
	"time"
)

// A switch closes browser CONNECT tunnels (both mux-style streams on
// one server) instead of leaving them on the previous exit.
func TestCloseAllEndsConnectTunnels(t *testing.T) {
	echo, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer echo.Close()
	go func() {
		for {
			c, err := echo.Accept()
			if err != nil {
				return
			}
			go func() { _, _ = io.Copy(c, c); _ = c.Close() }()
		}
	}()
	routed := NewRoutedOpener(backendOpener(echo.Addr().String()))
	server := NewSOCKSServer(routed, 5*time.Second, time.Minute, 0)
	addr := startMixedProxy(t, server)
	var readers []*struct {
		r io.Reader
		c net.Conn
	}
	for i := 0; i < 2; i++ {
		resp, reader, conn := rawRequest(t, addr, "CONNECT example.com:443 HTTP/1.1\r\nHost: example.com:443\r\n\r\n")
		if resp.StatusCode != 200 {
			t.Fatalf("CONNECT %d: %s", i, resp.Status)
		}
		if _, err := io.WriteString(conn, "ping"); err != nil {
			t.Fatal(err)
		}
		got := make([]byte, 4)
		if _, err := io.ReadFull(reader, got); err != nil || string(got) != "ping" {
			t.Fatalf("echo %q %v", got, err)
		}
		readers = append(readers, &struct {
			r io.Reader
			c net.Conn
		}{reader, conn})
	}
	server.CloseAll()
	routed.Close()
	for i, rc := range readers {
		_ = rc.c.SetReadDeadline(time.Now().Add(2 * time.Second))
		if _, err := rc.r.Read(make([]byte, 1)); err == nil {
			t.Fatalf("tunnel %d still open after CloseAll", i)
		}
	}
}

// Direct TCP, UDP, and DNS flows the engine opened die with it.
func TestRoutedCloseEndsDirectUDPAndDNS(t *testing.T) {
	routed := NewRoutedOpener(&countingOpener{})
	routed.dial = func(_ context.Context, network, _ string) (net.Conn, error) {
		if network == "udp" {
			return net.Dial("udp", "127.0.0.1:9")
		}
		a, b := net.Pipe()
		go func() { _, _ = io.Copy(b, b) }()
		return a, nil
	}
	direct, err := routed.OpenTunnel("192.168.1.1:80")
	if err != nil {
		t.Fatal(err)
	}
	udp, err := routed.OpenUDP("192.168.1.1:5353", "")
	if err != nil {
		t.Fatal(err)
	}
	dns, err := routed.OpenTunnel("1.1.1.1:53")
	if err != nil {
		t.Fatal(err)
	}
	routed.Close()
	if _, err := direct.Write([]byte("x")); err == nil {
		// net.Pipe write may race the close; a read must fail.
		_ = direct.SetReadDeadline(time.Now().Add(time.Second))
		if _, err := direct.Read(make([]byte, 1)); err == nil {
			t.Fatal("direct connection still open")
		}
	}
	if err := udp.WritePacket([]byte("x")); err == nil {
		if _, err := udp.ReadPacket(make([]byte, 8)); err == nil {
			t.Fatal("UDP tunnel still open")
		}
	}
	_ = dns.SetReadDeadline(time.Now().Add(time.Second))
	if _, err := dns.Read(make([]byte, 1)); err == nil {
		t.Fatal("DNS connection still open")
	}
	if _, err := routed.OpenTunnel("192.168.1.1:80"); err == nil {
		t.Fatal("closed engine opened a new tunnel")
	}
}
