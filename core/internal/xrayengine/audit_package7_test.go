package xrayengine

import (
	"fmt"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/xrayprofile"
)

// A bad new config must not kill the healthy running instance, and
// Connected turns true only after a probe carries traffic.
func TestBadSwitchKeepsOldEngineAndProbeConnects(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusNoContent)
	}))
	defer srv.Close()
	old := delayTestURL
	delayTestURL = srv.URL
	defer func() { delayTestURL = old }()

	port, err := freePort()
	if err != nil {
		t.Fatal(err)
	}
	cfg := fmt.Sprintf(`{"inbounds":[{"tag":"socks","listen":"127.0.0.1","port":%d,"protocol":"socks","settings":{"udp":true}}],"outbounds":[{"tag":"proxy","protocol":"freedom"}]}`, port)
	var e Engine
	if err := e.Start([]byte(cfg)); err != nil {
		t.Fatal(err)
	}
	defer e.Stop()
	deadline := time.Now().Add(10 * time.Second)
	for !e.Connected() && time.Now().Before(deadline) {
		time.Sleep(50 * time.Millisecond)
	}
	if !e.Connected() {
		t.Fatal("probe never marked connected")
	}
	if err := e.Start([]byte(`{"inbounds":[{"protocol":"nope"}]}`)); err == nil {
		t.Fatal("bad config accepted")
	}
	if !e.Running() {
		t.Fatal("bad switch killed the healthy engine")
	}
}

// The TCP precheck skips UDP transports, h3 anywhere in ALPN, and
// hostnames (system DNS would leak the server name).
func TestTcpPrecheckSkips(t *testing.T) {
	for _, p := range []*xrayprofile.Profile{
		{Protocol: "vless", Address: "127.0.0.1", Port: 1, Transport: "kcp"},
		{Protocol: "vless", Address: "127.0.0.1", Port: 1, Transport: "quic"},
		{Protocol: "vless", Address: "127.0.0.1", Port: 1, Transport: "xhttp", ALPN: []string{"h2", "h3"}},
		{Protocol: "vless", Address: "server.example", Port: 1, Transport: "tcp"},
	} {
		if err := tcpPrecheck(p); err != nil {
			t.Errorf("%+v: %v", p, err)
		}
	}
	// An IP literal on a closed TCP port still fails the precheck.
	p := &xrayprofile.Profile{Protocol: "vless", Address: "127.0.0.1", Port: 1, Transport: "tcp"}
	if err := tcpPrecheck(p); err == nil {
		t.Fatal("closed IP port passed precheck")
	}
}

// A config that never carries traffic fails the probe within its
// budget with a clear error, instead of connecting forever.
func TestProbeFailureIsBoundedAndReported(t *testing.T) {
	oldURL, oldBudget, oldInterval, oldAttempt := delayTestURL, probeBudget, probeInterval, probeAttempt
	delayTestURL = "https://127.0.0.1:1/generate_204"
	probeBudget, probeInterval, probeAttempt = 400*time.Millisecond, 50*time.Millisecond, 200*time.Millisecond
	defer func() {
		delayTestURL, probeBudget, probeInterval, probeAttempt = oldURL, oldBudget, oldInterval, oldAttempt
	}()
	port, err := freePort()
	if err != nil {
		t.Fatal(err)
	}
	cfg := fmt.Sprintf(`{"inbounds":[{"tag":"socks","listen":"127.0.0.1","port":%d,"protocol":"socks","settings":{"udp":true}}],"outbounds":[{"tag":"proxy","protocol":"freedom"}]}`, port)
	var e Engine
	if err := e.Start([]byte(cfg)); err != nil {
		t.Fatal(err)
	}
	defer e.Stop()
	deadline := time.Now().Add(5 * time.Second)
	for e.ProbeError() == "" && time.Now().Before(deadline) {
		time.Sleep(20 * time.Millisecond)
	}
	if e.ProbeError() == "" {
		t.Fatal("probe never reported its failure")
	}
	if e.Connected() {
		t.Fatal("failed probe marked connected")
	}
}
