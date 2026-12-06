package xrayengine

import (
	"fmt"
	"io"
	"net"
	"net/http"
	"sync/atomic"
	"testing"
	"time"

	"golang.org/x/net/proxy"
)

func TestEngineFreedomThroughSocks(t *testing.T) {
	// A local HTTP server reached through the engine's socks inbound and a
	// freedom outbound: no external network, but the whole instance,
	// inbound, routing, outbound dial (and protect hook) run for real.
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer ln.Close()
	go http.Serve(ln, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		io.WriteString(w, "bluegate")
	}))

	var protected atomic.Int64
	if err := SetProtector(func(fd int) bool {
		if fd >= 0 {
			protected.Add(1)
		}
		return true
	}); err != nil {
		t.Fatal(err)
	}
	defer SetProtector(nil)

	port, err := freePort()
	if err != nil {
		t.Fatal(err)
	}
	cfg := fmt.Sprintf(`{
	  "log": {"loglevel": "warning"},
	  "stats": {},
	  "policy": {"system": {"statsOutboundUplink": true, "statsOutboundDownlink": true}},
	  "inbounds": [{"tag": "socks", "listen": "127.0.0.1", "port": %d,
	    "protocol": "socks", "settings": {"udp": true}}],
	  "outbounds": [{"tag": "proxy", "protocol": "freedom"}]
	}`, port)
	if err := ValidateConfig([]byte(cfg)); err != nil {
		t.Fatal(err)
	}
	var e Engine
	if err := e.Start([]byte(cfg)); err != nil {
		t.Fatal(err)
	}
	defer e.Stop()
	if !e.Running() {
		t.Fatal("not running after Start")
	}
	dialer, err := proxy.SOCKS5("tcp", fmt.Sprintf("127.0.0.1:%d", port), nil, proxy.Direct)
	if err != nil {
		t.Fatal(err)
	}
	client := &http.Client{
		Timeout:   10 * time.Second,
		Transport: &http.Transport{DialContext: dialer.(proxy.ContextDialer).DialContext},
	}
	resp, err := client.Get("http://" + ln.Addr().String() + "/")
	if err != nil {
		t.Fatal(err)
	}
	body, _ := io.ReadAll(resp.Body)
	resp.Body.Close()
	if string(body) != "bluegate" {
		t.Fatalf("body = %q", body)
	}
	client.CloseIdleConnections()
	if protected.Load() == 0 {
		t.Error("protect callback never called for the outbound socket")
	}
	// Counters land as the connection closes; give them a moment.
	var up, down int64
	for deadline := time.Now().Add(2 * time.Second); time.Now().Before(deadline); {
		up, down = e.Stats()
		if up > 0 && down > 0 {
			break
		}
		time.Sleep(20 * time.Millisecond)
	}
	if up == 0 || down == 0 {
		t.Errorf("stats up=%d down=%d, want both > 0", up, down)
	}
	e.Stop()
	if e.Running() {
		t.Error("still running after Stop")
	}
	if up, down := e.Stats(); up != 0 || down != 0 {
		t.Errorf("stats after stop = %d,%d", up, down)
	}
}

func TestEngineErrors(t *testing.T) {
	var e Engine
	if err := e.StartLink("not-a-link"); err == nil {
		t.Error("bad link started")
	}
	if err := ValidateConfig([]byte("{nope")); err == nil {
		t.Error("bad config validated")
	}
	if _, err := MeasureDelay("vless://bad", time.Second); err == nil {
		t.Error("bad link measured")
	}
}
