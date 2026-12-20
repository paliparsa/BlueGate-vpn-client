package service

// The Aether engine mode (engine.mode "aether"): the pinned Aether
// engine runs as a child process (internal/warp SessionManager) with
// route warp / psiphon / warp-psiphon. The fixed local listener and TUN
// serving dial through the session's final-exit SOCKS; while the session
// is switching or down there is no exit and tunnels fail closed, never
// direct. No UI tab or shop entitlement exists yet. Psiphon routes use
// the built-in public bootstrap (not a dedicated config) until a
// dedicated provider is delivered; values/link never leave the core.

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

// aetherManager returns the daemon's session manager. No dedicated
// provider is installed yet, so Psiphon routes use the public bootstrap.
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
		return warp.SessionStatus{Phase: "stopped", Preset: warp.DefaultPresetName, Actions: warp.ActionStatus{
			RenewWarpKey:  warp.RenewalStatus{State: "idle"},
			ScanEndpoints: warp.ScanStatus{State: "idle", Results: []warp.EndpointCandidate{}},
		}}
	}
	return m.Status()
}

// AetherView is the future tab's contract: status + saved pencil
// settings + action state. Local-token only (see entitlementArea);
// the general /api/status carries AetherStatus without settings.
type AetherView struct {
	warp.SessionStatus
	Settings warp.AetherConfig `json:"settings"`
}

func (d *Daemon) AetherView() AetherView {
	return AetherView{SessionStatus: d.AetherStatus(), Settings: d.config().Aether}
}

func (d *Daemon) aetherEntitled() bool {
	return !d.entitlementGate.Load() ||
		(d.entitlementOpen("connectCurrent") && d.entitlementOpen("connectPsiphon"))
}

var errAetherEntitlement = errors.New("entitlement_closed: this connection is not included in the current license")
var errAetherConnected = errors.New("aether_connected: disconnect before this action")

// SetAetherSettings validates, saves, and (when aether mode is selected)
// applies new settings with probe/rollback in the session manager.
func (d *Daemon) SetAetherSettings(cfg warp.AetherConfig) (warp.SessionStatus, error) {
	normalized, err := cfg.Normalize()
	if err != nil {
		return warp.SessionStatus{}, err
	}
	if !d.aetherEntitled() {
		return warp.SessionStatus{}, errAetherEntitlement
	}
	if d.aetherManager().OperationBusy() {
		return d.AetherStatus(), errors.New("aether_busy: another Aether operation is already running")
	}
	d.mu.Lock()
	previous := d.cfg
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
			// The session rolled back to the previous config; the
			// stored settings roll back with it, so what the tab
			// shows, what carries traffic, and what the next
			// connect uses stay the same config.
			if config.Save(d.paths.Config, previous) == nil {
				d.mu.Lock()
				d.cfg = previous
				d.mu.Unlock()
			}
			return d.AetherStatus(), err
		}
	}
	return d.AetherStatus(), nil
}

// RenewWarpKey is the future tab's "new WARP key" button. Explicit
// confirmation, entitlement, and a disconnected core are required.
func (d *Daemon) RenewWarpKey(ctx context.Context, confirm bool) (AetherView, error) {
	if !d.aetherEntitled() {
		return d.AetherView(), errAetherEntitlement
	}
	if !d.isOff() {
		return d.AetherView(), errAetherConnected
	}
	err := d.aetherManager().RenewWarpKey(ctx, confirm)
	return d.AetherView(), err
}

// StartEndpointScan is the future tab's endpoint scanner button.
func (d *Daemon) StartEndpointScan(req warp.ScanRequest) (AetherView, error) {
	if !d.aetherEntitled() {
		return d.AetherView(), errAetherEntitlement
	}
	if !d.isOff() {
		return d.AetherView(), errAetherConnected
	}
	if req.Config.SchemaVersion == 0 {
		req.Config = d.config().Aether
	}
	_, err := d.aetherManager().StartEndpointScan(req)
	return d.AetherView(), err
}

func (d *Daemon) CancelAetherAction() AetherView {
	d.aetherManager().CancelAction()
	return d.AetherView()
}

// ApplyScannedEndpoint saves a successful scan result into the pencil
// settings. Disconnected only, so applying never yanks a live tunnel.
func (d *Daemon) ApplyScannedEndpoint(slot, endpoint string) (AetherView, error) {
	if !d.aetherEntitled() {
		return d.AetherView(), errAetherEntitlement
	}
	if !d.isOff() {
		return d.AetherView(), errAetherConnected
	}
	cfg, err := d.aetherManager().ApplyScannedEndpoint(d.config().Aether, slot, endpoint)
	if err != nil {
		return d.AetherView(), err
	}
	if _, err := d.SetAetherSettings(cfg); err != nil {
		return d.AetherView(), err
	}
	return d.AetherView(), nil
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

func aetherErrorCode(err error) int {
	switch {
	case strings.Contains(err.Error(), "entitlement_closed"):
		return http.StatusForbidden
	case strings.Contains(err.Error(), "aether_busy"), strings.Contains(err.Error(), "aether_connected"):
		return http.StatusConflict
	default:
		return http.StatusBadRequest
	}
}

func (s *dashboardServer) handleAether(w http.ResponseWriter, r *http.Request) {
	if r.Method == http.MethodGet {
		writeJSON(w, http.StatusOK, s.d.AetherView())
		return
	}
	var cfg warp.AetherConfig
	if !readJSON(w, r, &cfg) {
		return
	}
	_, err := s.d.SetAetherSettings(cfg)
	if err != nil {
		writeJSON(w, aetherErrorCode(err), map[string]any{"error": err.Error(), "status": s.d.AetherView()})
		return
	}
	writeJSON(w, http.StatusOK, s.d.AetherView())
}

// handleAetherAction runs the tab actions: renew-warp-key,
// scan-endpoints, cancel-scan, apply-endpoint. Local token only via
// entitlementArea; entitlement is re-checked in the daemon methods.
func (s *dashboardServer) handleAetherAction(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Action         string            `json:"action"`
		Confirm        bool              `json:"confirm"`
		Config         warp.AetherConfig `json:"config"`
		Slot           string            `json:"slot"`
		Endpoint       string            `json:"endpoint"`
		Limit          int               `json:"limit"`
		TimeoutSeconds int               `json:"timeout_seconds"`
	}
	if !readJSON(w, r, &in) {
		return
	}
	var view AetherView
	var err error
	switch in.Action {
	case "renew-warp-key":
		ctx, cancel := context.WithTimeout(r.Context(), 3*time.Minute)
		defer cancel()
		view, err = s.d.RenewWarpKey(ctx, in.Confirm)
	case "scan-endpoints":
		view, err = s.d.StartEndpointScan(warp.ScanRequest{
			Config: in.Config, Slot: in.Slot, Limit: in.Limit, TimeoutSeconds: in.TimeoutSeconds,
		})
	case "cancel-scan", "cancel-action":
		view = s.d.CancelAetherAction()
	case "apply-endpoint":
		view, err = s.d.ApplyScannedEndpoint(in.Slot, in.Endpoint)
	default:
		writeError(w, http.StatusBadRequest, "unknown Aether action")
		return
	}
	if err != nil {
		writeJSON(w, aetherErrorCode(err), map[string]any{"error": err.Error(), "status": view})
		return
	}
	writeJSON(w, http.StatusOK, view)
}
