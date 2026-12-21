package service

import (
	"testing"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/proxy"
)

// Without a configured login the main listener enforces a random
// per-daemon one (LAN listen included); system-proxy "set" keeps it
// open; a configured login is used as-is in every mode.
func TestEffectiveProxyCredentials(t *testing.T) {
	d := &Daemon{}
	cfg := config.Config{}
	cfg.Proxy.Listen = "0.0.0.0:10810"
	cfg.SystemProxy.Mode = config.SystemProxyClear
	user, password := d.effectiveProxyCredentials(cfg, true)
	if user == "" || len(password) < 20 {
		t.Fatalf("random credentials %q %q", user, password)
	}
	if u, p := d.effectiveProxyCredentials(cfg, true); u != user || p != password {
		t.Fatalf("credentials changed within one daemon: %q %q", u, p)
	}
	cfg.SystemProxy.Mode = config.SystemProxyTun
	if u, p := d.effectiveProxyCredentials(cfg, true); u != user || p != password {
		t.Fatalf("tun mode credentials %q %q", u, p)
	}
	cfg.SystemProxy.Mode = config.SystemProxySet
	if u, p := d.effectiveProxyCredentials(cfg, true); u != "" || p != "" {
		t.Fatalf("system-proxy set must stay open, got %q %q", u, p)
	}
	cfg.Proxy.Username, cfg.Proxy.Password = "mine", "secret"
	if u, p := d.effectiveProxyCredentials(cfg, true); u != "mine" || p != "secret" {
		t.Fatalf("configured credentials %q %q", u, p)
	}
	other := &Daemon{}
	cfg.Proxy.Username, cfg.Proxy.Password = "", ""
	cfg.SystemProxy.Mode = config.SystemProxyClear
	if u, p := other.effectiveProxyCredentials(cfg, false); u == user && p == password {
		t.Fatal("two daemons share random credentials")
	}
}

// applyProxyAuth records the effective login on the engine, which is
// what ProxyEndpoint and the status report.
func TestApplyProxyAuthRecordsOnEngine(t *testing.T) {
	d := &Daemon{}
	engine := &proxyEngine{}
	socks := proxy.NewSOCKSServer(nil, 0, 0, 0)
	cfg := config.Config{}
	cfg.SystemProxy.Mode = config.SystemProxyClear
	d.applyProxyAuth(cfg, engine, socks)
	if socks.Auth == nil {
		t.Fatal("listener has no auth")
	}
	user, password := engineProxyCredentials(engine)
	if user == "" || password == "" || user != engine.proxyUser {
		t.Fatalf("recorded %q %q", user, password)
	}
	// System-proxy set: recorded as known-open, not as the config's.
	cfg.SystemProxy.Mode = config.SystemProxySet
	d.applyProxyAuth(cfg, engine, socks)
	if socks.Auth != nil {
		t.Fatal("system-proxy set listener must stay open")
	}
	if user, password := engineProxyCredentials(engine); user != "" || password != "" {
		t.Fatalf("recorded open %q %q", user, password)
	}
}
