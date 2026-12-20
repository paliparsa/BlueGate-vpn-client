package service

// The Aether engine mode (engine.mode "aether", package 2): the pinned
// Aether engine runs as a child process (internal/warp SessionManager)
// with route warp / psiphon / warp-psiphon. The fixed local listener and
// TUN serving dial through the session's final-exit SOCKS; while the
// session is switching or down there is no exit and tunnels fail closed,
// never direct. No UI tab or shop entitlement exists yet: the authorized
// Psiphon config provider arrives in package 3, so Psiphon routes fail
// closed with authorized_config_missing in normal builds.

import (
	"context"
	"errors"
	"net"
	"net/http"
	"path/filepath"
	"strconv"
	"strings"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/proxy"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/warp"
)

func aetherMode(cfg config.Config) bool { return cfg.Engine.Mode == config.EngineAether }

// aetherManager returns the daemon's session manager, creating it with no
// authorized-config provider (package 3 supplies one).
func (d *Daemon) aetherManager() *warp.SessionManager {
	d.aetherMu.Lock()
	defer d.aetherMu.Unlock()
	if d.aether == nil {
		d.aether = warp.NewSessionManager(filepath.Join(d.paths.Dir, "aether"), nil)
		if d.entitlementGate.Load() {
			d.aether.SetEntitled(d.entitlementOpen("connectCurrent") && d.entitlementOpen("connectPsiphon"))
		}
	}
	return d.aether
}

func (d *Daemon) aetherSetEntitled(open bool) {
	d.aetherMu.Lock()
	m := d.aether
	d.aetherMu.Unlock()
	if m != nil {
		m.SetEntitled(open)
	}
}

// AetherStatus is the session status for the app (no config values).
func (d *Daemon) AetherStatus() warp.SessionStatus {
	d.aetherMu.Lock()
	m := d.aether
	d.aetherMu.Unlock()
	if m == nil {
		return warp.SessionStatus{Phase: "stopped"}
	}
	return m.Status()
}

// SetAetherSettings validates, saves, and (when aether mode is selected)
// applies new settings with probe/rollback in the session manager.
func (d *Daemon) SetAetherSettings(cfg warp.AetherConfig) (warp.SessionStatus, error) {
	normalized, err := cfg.Normalize()
	if err != nil {
		return warp.SessionStatus{}, err
	}
	if d.entitlementGate.Load() && !(d.entitlementOpen("connectCurrent") && d.entitlementOpen("connectPsiphon")) {
		return warp.SessionStatus{}, errors.New("entitlement_closed: this connection is not included in the current license")
	}
	d.mu.Lock()
	next := d.cfg
	next.Aether = normalized
	d.mu.Unlock()
	if err := next.Validate(); err != nil {
		return warp.SessionStatus{}, err
	}
	if err := config.Save(d.paths.Config, next); err != nil {
		return warp.SessionStatus{}, err
	}
	d.mu.Lock()
	d.cfg = next
	d.mu.Unlock()
	if aetherMode(next) && !d.isOff() {
		ctx, cancel := context.WithTimeout(context.Background(), 10*time.Minute)
		defer cancel()
		if err := d.aetherManager().Switch(ctx, normalized); err != nil {
			return d.AetherStatus(), err
		}
	}
	return d.AetherStatus(), nil
}

func (d *Daemon) startAetherEngine(cfg config.Config, ln net.Listener) (*proxyEngine, error) {
	if d.entitlementGate.Load() && !(d.entitlementOpen("connectCurrent") && d.entitlementOpen("connectPsiphon")) {
		_ = ln.Close()
		return nil, errors.New("entitlement_closed: this connection is not included in the current license")
	}
	manager := d.aetherManager()
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Minute)
	err := manager.Switch(ctx, cfg.Aether)
	cancel()
	if err != nil {
		_ = ln.Close()
		return nil, err
	}
	engine := &proxyEngine{
		cfg: cfg, statusFile: d.paths.Status, listener: ln,
		transport: "aether", startedAt: time.Now(),
		aetherStop: manager.Stop,
	}
	engine.idle.lastUsed = engine.startedAt
	upstream := &aetherUpstream{manager: manager, route: cfg.Aether.Route}
	routed := proxy.NewRoutedOpener(upstream)
	routed.SetNoDirect(true)
	routed.SetUDPAllPorts(true)
	engine.routed = routed
	socks := proxy.NewSOCKSServer(routed, config.HandshakeTimeout, config.IdleTimeout, cfg.Proxy.MaxConnections)
	socks.Auth = proxy.SOCKSCredentials(cfg.Proxy.Username, cfg.Proxy.Password)
	socks.Notices = d.notices
	socks.Conns, socks.Transport = d.conns, engine.currentTransport
	engine.socks = socks
	go proxy.ServeSOCKS(ln, socks)
	tunUser, tunPassword := d.tunCredentials()
	tunSOCKS := proxy.NewSOCKSServer(routed, config.HandshakeTimeout, config.IdleTimeout, tunMaxConnections)
	tunSOCKS.Auth = proxy.SOCKSCredentials(tunUser, tunPassword)
	tunSOCKS.Notices = d.notices
	tunSOCKS.Conns, tunSOCKS.Inbound, tunSOCKS.Transport = d.conns, "tun", engine.currentTransport
	tunSOCKS.Allow, tunSOCKS.AllowUDP = d.TunnelAllows, d.TunnelAllowsUDP
	engine.tunSOCKS = tunSOCKS
	engine.connected = true
	logx.Info("Aether engine started listen=%s route=%s protocol=%s", ln.Addr().String(), cfg.Aether.Route, cfg.Aether.Protocol)
	return engine, nil
}

// aetherUpstream dials through the session's final-exit SOCKS. No exit
// (switching/down) fails closed.
type aetherUpstream struct {
	manager *warp.SessionManager
	route   string
}

func (u *aetherUpstream) OpenTunnel(authority string) (net.Conn, error) {
	exit := u.manager.ExitAddr()
	if exit == "" {
		return nil, proxy.NotConnected(errors.New("the Aether connection is not up"))
	}
	return (&xrayUpstream{socksAddr: exit}).OpenTunnel(authority)
}

func (u *aetherUpstream) OpenUDP(authority, clientKey string) (proxy.UDPTunnel, error) {
	_, portText, err := net.SplitHostPort(authority)
	if err != nil {
		return nil, err
	}
	port, _ := strconv.Atoi(portText)
	if !warp.UDPAllowed(warp.AetherConfig{Route: u.route}, port) {
		// Psiphon routes: non-DNS UDP is dropped, never direct. DNS is
		// answered by RoutedOpener over DoH through the tunnel.
		return nil, proxy.ErrUDPPort
	}
	exit := u.manager.ExitAddr()
	if exit == "" {
		return nil, proxy.NotConnected(errors.New("the Aether connection is not up"))
	}
	return (&xrayUpstream{socksAddr: exit}).OpenUDP(authority, clientKey)
}

func (s *dashboardServer) handleAether(w http.ResponseWriter, r *http.Request) {
	if r.Method == http.MethodGet {
		writeJSON(w, http.StatusOK, s.d.AetherStatus())
		return
	}
	var cfg warp.AetherConfig
	if !readJSON(w, r, &cfg) {
		return
	}
	status, err := s.d.SetAetherSettings(cfg)
	if err != nil {
		code := http.StatusBadRequest
		if strings.Contains(err.Error(), "entitlement_closed") {
			code = http.StatusForbidden
		}
		writeJSON(w, code, map[string]any{"error": err.Error(), "status": status})
		return
	}
	writeJSON(w, http.StatusOK, status)
}
