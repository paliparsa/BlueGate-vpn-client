//go:build e2e

package tunservice

import (
	"context"
	"encoding/binary"
	"io"
	"net"
	"strconv"
	"sync"
	"testing"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/egress"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
)

type targets struct {
	mu   sync.Mutex
	seen []string
}

func (s *targets) add(target string) {
	s.mu.Lock()
	s.seen = append(s.seen, target)
	s.mu.Unlock()
}

func (s *targets) list() []string {
	s.mu.Lock()
	defer s.mu.Unlock()
	return append([]string(nil), s.seen...)
}

func (s *targets) count(target string) int {
	n := 0
	for _, x := range s.list() {
		if x == target {
			n++
		}
	}
	return n
}

func (s *targets) has(target string) bool {
	for _, x := range s.list() {
		if x == target {
			return true
		}
	}
	return false
}

// standIn serves SOCKS5 (user u, password p) on loopback like the core's
// TUN listener, connecting through egress.
func standIn(t *testing.T) (string, *targets) {
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { ln.Close() })
	seen := &targets{}
	go func() {
		for {
			c, err := ln.Accept()
			if err != nil {
				return
			}
			go serveSOCKS(c, seen)
		}
	}()
	return ln.Addr().String(), seen
}

func serveSOCKS(c net.Conn, seen *targets) {
	defer c.Close()
	_ = c.SetDeadline(time.Now().Add(time.Minute))
	b := make([]byte, 256)
	read := func(n int) []byte {
		if _, err := io.ReadFull(c, b[:n]); err != nil {
			return nil
		}
		return b[:n]
	}
	// Greeting, then the user and password.
	if h := read(2); h == nil || read(int(h[1])) == nil {
		return
	}
	c.Write([]byte{5, 2})
	if h := read(2); h == nil || read(int(h[1])) == nil {
		return
	}
	if l := read(1); l == nil || read(int(l[0])) == nil {
		return
	}
	c.Write([]byte{1, 0})
	req := read(4)
	if req == nil {
		return
	}
	var host string
	switch req[3] {
	case 1:
		host = net.IP(append([]byte(nil), read(4)...)).String()
	case 3:
		l := read(1)
		if l == nil {
			return
		}
		host = string(read(int(l[0])))
	case 4:
		host = net.IP(append([]byte(nil), read(16)...)).String()
	default:
		return
	}
	p := read(2)
	if p == nil {
		return
	}
	target := net.JoinHostPort(host, strconv.Itoa(int(binary.BigEndian.Uint16(p))))
	seen.add(target)
	if egress.DiagnosticsEnabled() {
		logx.Info("egress diagnostic: stand-in asked target=%s seen=%v", target, seen.list())
	}
	ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
	up, err := egress.DialContext(ctx, "tcp", target)
	cancel()
	if egress.DiagnosticsEnabled() {
		local := "<none>"
		if up != nil && up.LocalAddr() != nil {
			local = up.LocalAddr().String()
		}
		logx.Info("egress diagnostic: stand-in dial target=%s local=%s err=%v", target, local, err)
	}
	if err != nil {
		c.Write([]byte{5, 4, 0, 1, 0, 0, 0, 0, 0, 0})
		return
	}
	defer up.Close()
	c.Write([]byte{5, 0, 0, 1, 0, 0, 0, 0, 0, 0})
	_ = c.SetDeadline(time.Time{})
	done := make(chan struct{}, 2)
	go func() { io.Copy(up, c); done <- struct{}{} }()
	go func() { io.Copy(c, up); done <- struct{}{} }()
	<-done
}
