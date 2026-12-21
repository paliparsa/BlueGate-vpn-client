package service

import (
	"crypto/rand"
	"encoding/base64"
	"encoding/hex"
	"sync"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/proxy"
)

// proxyAuth is the main SOCKS5/HTTP listener's effective login
// (security package 5). The configured login wins when the user set
// one. Without one, a random login is made once per daemon and
// enforced — including on a LAN listen address — so other local
// processes/apps cannot use the proxy just by knowing its port. The
// one exception is system_proxy.mode "set": the OS system-proxy
// setting cannot carry a login, so the listener stays open then
// (warned once) or the system proxy would break for every app.
type proxyAuth struct {
	mu             sync.Mutex
	user, password string
	warnedOpen     bool
}

// effectiveProxyCredentials is the login the main listener enforces
// for cfg. warn logs the open-listener warning (engine starts only,
// once per daemon); status/endpoint reads pass false.
func (d *Daemon) effectiveProxyCredentials(cfg config.Config, warn bool) (user, password string) {
	if cfg.Proxy.Username != "" {
		return cfg.Proxy.Username, cfg.Proxy.Password
	}
	if cfg.SystemProxy.Mode == config.SystemProxySet {
		if warn {
			d.proxyAuth.mu.Lock()
			if !d.proxyAuth.warnedOpen {
				d.proxyAuth.warnedOpen = true
				logx.Warn("the SOCKS5/HTTP proxy has no password while the system proxy is set (the system setting cannot carry a login); other local programs can use it listen=%s", cfg.Proxy.Listen)
			}
			d.proxyAuth.mu.Unlock()
		}
		return "", ""
	}
	d.proxyAuth.mu.Lock()
	defer d.proxyAuth.mu.Unlock()
	if d.proxyAuth.password == "" {
		u := make([]byte, 6)
		_, _ = rand.Read(u)
		p := make([]byte, 24)
		_, _ = rand.Read(p)
		d.proxyAuth.user = "bg-" + hex.EncodeToString(u)
		d.proxyAuth.password = base64.RawURLEncoding.EncodeToString(p)
	}
	return d.proxyAuth.user, d.proxyAuth.password
}

// applyProxyAuth sets socks' login from cfg's effective credentials
// and records them on the engine, so ProxyEndpoint and the status
// report the login the running listener really enforces even after
// the config's mode changes under it.
func (d *Daemon) applyProxyAuth(cfg config.Config, engine *proxyEngine, socks *proxy.SOCKSServer) {
	user, password := d.effectiveProxyCredentials(cfg, true)
	socks.Auth = proxy.SOCKSCredentials(user, password)
	engine.proxyUser, engine.proxyPassword = user, password
	engine.proxyAuthKnown = true
}

// engineProxyCredentials is the running engine's recorded login,
// falling back to its config's for engines built by hand (tests).
func engineProxyCredentials(engine *proxyEngine) (user, password string) {
	if engine.proxyAuthKnown {
		return engine.proxyUser, engine.proxyPassword
	}
	return engine.cfg.Proxy.Username, engine.cfg.Proxy.Password
}
