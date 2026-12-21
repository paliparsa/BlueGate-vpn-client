package xrayengine

import (
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"sync/atomic"
	"testing"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/xrayprofile"
	"golang.org/x/net/proxy"
)

func mustConfigOptions(t *testing.T, opts Options) xrayprofile.ConfigOptions {
	t.Helper()
	configOptions, err := opts.ConfigOptions(10808)
	if err != nil {
		t.Fatal(err)
	}
	return configOptions
}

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
	// The inbound's per-start login; without it the dial is refused.
	user, password := e.SocksCredentials()
	if user == "" || password == "" {
		t.Fatal("no inbound credentials after Start")
	}
	dialer, err := proxy.SOCKS5("tcp", fmt.Sprintf("127.0.0.1:%d", port),
		&proxy.Auth{User: user, Password: password}, proxy.Direct)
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

// Package 4: a generated policy-group config (balancer + observatory
// per strategy) must load in the real embedded core.
func TestPolicyGroupConfigLoads(t *testing.T) {
	links := []string{
		"vless://11111111-2222-3333-4444-555555555555@a.example.com:443?security=tls&type=tcp#A",
		"trojan://secret@b.example.com:8443#B",
	}
	for _, strategy := range []string{"leastPing", "leastLoad", "random"} {
		opts := Options{PolicyLinks: links, PolicyStrategy: strategy}
		profiles, err := opts.PolicyProfiles()
		if err != nil {
			t.Fatal(err)
		}
		cfg, err := xrayprofile.BuildConfig(profiles[0], mustConfigOptions(t, opts))
		if err != nil {
			t.Fatalf("%s: %v", strategy, err)
		}
		if err := ValidateConfig(cfg); err != nil {
			t.Fatalf("%s: core rejected group config: %v", strategy, err)
		}
	}
}

// Package 7: a generated proxy-chain config (dialerProxy hops,
// incl. a WireGuard and a SOCKS hop) must load in the real core.
func TestProxyChainConfigLoads(t *testing.T) {
	links := []string{
		"wireguard://AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=@a.example.com:51820?publickey=BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB%3D&address=172.16.0.2%2F32#A",
		"socks://user:pass@b.example.com:1080#B",
		"vless://11111111-2222-3333-4444-555555555555@c.example.com:443?security=tls&type=tcp#C",
	}
	opts := Options{ChainLinks: links}
	profiles, err := opts.ChainProfiles()
	if err != nil {
		t.Fatal(err)
	}
	cfg, err := xrayprofile.BuildConfig(profiles[len(profiles)-1],
		mustConfigOptions(t, opts))
	if err != nil {
		t.Fatal(err)
	}
	if err := ValidateConfig(cfg); err != nil {
		t.Fatalf("core rejected chain config: %v", err)
	}
}

// Package 8: a config with global fragment, finer mux/sniffing,
// log level and domain strategy must load in the real core,
// including a SOCKS profile (no transport of its own).
func TestCoreSettingsConfigLoads(t *testing.T) {
	opts := Options{
		Fragment: true, FragmentPackets: "tlshello",
		FragmentLength: "100-200", FragmentInterval: "10-20",
		Mux: true, MuxConcurrency: 8, MuxXudpConcurrency: 16,
		MuxXudpProxyUDP443: "reject",
		SniffDestOverride:  []string{"tls", "fakedns"},
		SniffRouteOnly:     true,
		LogLevel:           "error",
		DomainStrategy:     "IPOnDemand",
	}
	for _, link := range []string{
		"vless://11111111-2222-3333-4444-555555555555@a.example.com:443?security=tls&type=tcp#A",
		"socks://user:pass@b.example.com:1080#B",
	} {
		p, err := xrayprofile.ParseLink(link)
		if err != nil {
			t.Fatal(err)
		}
		cfg, err := xrayprofile.BuildConfig(p, mustConfigOptions(t, opts))
		if err != nil {
			t.Fatal(err)
		}
		if err := ValidateConfig(cfg); err != nil {
			t.Fatalf("core rejected core-settings config for %s: %v", link, err)
		}
	}
}

// Real delay (v1.43.0, PattNG/PattN method): two timed requests on one
// kept-alive connection, the smaller reported, so the cold first
// handshake does not inflate the number.
func TestMeasureRealDelayBestOfTwo(t *testing.T) {
	var requests atomic.Int64
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if requests.Add(1) == 1 {
			time.Sleep(150 * time.Millisecond) // cold handshake stand-in
		}
		w.WriteHeader(http.StatusNoContent)
	}))
	defer srv.Close()
	ms, err := measureRealDelay(srv.Client(), srv.URL, 3*time.Second)
	if err != nil {
		t.Fatal(err)
	}
	if requests.Load() != 2 {
		t.Fatalf("requests = %d, want two timed attempts", requests.Load())
	}
	if ms >= 150 {
		t.Fatalf("delay = %dms, want the smaller of the two attempts", ms)
	}
}

func TestMeasureRealDelayBrokenFailsFast(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		time.Sleep(5 * time.Second)
	}))
	defer srv.CloseClientConnections()
	start := time.Now()
	if _, err := measureRealDelay(srv.Client(), srv.URL, 300*time.Millisecond); err == nil {
		t.Fatal("hanging endpoint measured")
	}
	if elapsed := time.Since(start); elapsed > 2*time.Second {
		t.Fatalf("broken profile took %v, want fail-fast inside the budget", elapsed)
	}
}

// A working server whose first (cold) request fails or times out is not
// painted red: the second attempt still counts.
func TestMeasureRealDelaySecondAttemptSaves(t *testing.T) {
	var requests atomic.Int64
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if requests.Add(1) == 1 {
			w.WriteHeader(http.StatusBadGateway)
			return
		}
		w.WriteHeader(http.StatusNoContent)
	}))
	defer srv.Close()
	if _, err := measureRealDelay(srv.Client(), srv.URL, 3*time.Second); err != nil {
		t.Fatalf("second attempt should save the test: %v", err)
	}
}

// PattNG's 1s TCP pre-check: reachable server passes, dead port fails,
// WireGuard skips it.
func TestTCPPrecheck(t *testing.T) {
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer ln.Close()
	port := ln.Addr().(*net.TCPAddr).Port
	ok := &xrayprofile.Profile{Protocol: xrayprofile.ProtocolVLESS, Address: "127.0.0.1", Port: port}
	if err := tcpPrecheck(ok); err != nil {
		t.Fatalf("reachable server rejected: %v", err)
	}
	dead := &xrayprofile.Profile{Protocol: xrayprofile.ProtocolVLESS, Address: "127.0.0.1", Port: 1}
	if err := tcpPrecheck(dead); err == nil {
		t.Fatal("dead port passed the pre-check")
	}
	wg := &xrayprofile.Profile{Protocol: xrayprofile.ProtocolWireGuard, Address: "127.0.0.1", Port: 1}
	if err := tcpPrecheck(wg); err != nil {
		t.Fatalf("WireGuard must skip the pre-check: %v", err)
	}
}
