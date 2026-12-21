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
	"reflect"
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
		d.aether.SetScanSaver(d.saveScannedAetherSettings)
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
			ScanEndpoints: warp.ScanStatus{State: "idle"},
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

// SetAetherSettings validates, saves, and (when aether mode is
// selected and on) starts applying the new settings in the
// background with probe/rollback. It returns at once with the busy
// operation status (generation/phase/deadline); the caller polls
// AetherStatus for the outcome. On a probe/start failure the
// session rolls back to the previous config and the stored
// settings roll back with it, so what the tab shows, what carries
// traffic, and what the next connect uses stay the same config. A
// cancelled operation keeps the saved settings for the next
// connect (the user stopped this attempt, not the edit).
func (d *Daemon) SetAetherSettings(cfg warp.AetherConfig) (warp.SessionStatus, error) {
	normalized, err := cfg.Normalize()
	if err != nil {
		return warp.SessionStatus{}, err
	}
	entitled := d.aetherEntitled()
	// Security package 1: resetting to the exact hidden preset is
	// always allowed, even after catalog/Psiphon revocation, so
	// stale catalog settings cannot remain in the core. It never
	// live-switches a connection while entitlement is closed.
	preset, _ := warp.DefaultAetherConfig().Normalize()
	resetting := reflect.DeepEqual(normalized, preset)
	if !entitled && !resetting {
		return warp.SessionStatus{}, errAetherEntitlement
	}
	d.aetherSettingsMu.Lock()
	defer d.aetherSettingsMu.Unlock()
	manager := d.aetherManager()
	if manager.OperationBusy() {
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
	if entitled && aetherMode(next) && !d.isOff() {
		_, err := manager.SwitchAsync(context.Background(), normalized, func(switchErr error) {
			if switchErr == nil || warp.IsCancelled(switchErr) {
				return
			}
			d.rollbackAetherSettings(previous, normalized)
		})
		if err != nil {
			// Never started (busy/entitlement raced the save):
			// the stored settings roll back at once.
			d.rollbackAetherSettingsLocked(previous, normalized)
			return d.AetherStatus(), err
		}
	}
	return d.AetherStatus(), nil
}

// rollbackAetherSettings restores previous as the stored config,
// unless a newer save has already replaced the failed settings.
func (d *Daemon) rollbackAetherSettings(previous config.Config, failed warp.AetherConfig) {
	d.aetherSettingsMu.Lock()
	defer d.aetherSettingsMu.Unlock()
	d.rollbackAetherSettingsLocked(previous, failed)
}

func (d *Daemon) rollbackAetherSettingsLocked(previous config.Config, failed warp.AetherConfig) {
	d.mu.Lock()
	current := d.cfg
	d.mu.Unlock()
	if !reflect.DeepEqual(current.Aether, failed) {
		return
	}
	restored := current
	restored.Aether = previous.Aether
	if config.Save(d.paths.Config, restored) == nil {
		d.mu.Lock()
		// Keep any unrelated change that landed meanwhile.
		if reflect.DeepEqual(d.cfg.Aether, failed) {
			d.cfg.Aether = previous.Aether
		}
		d.mu.Unlock()
	}
}

// RenewWarpKey is the future tab's "new WARP key" button. Explicit
// confirmation, entitlement, and a disconnected core are required.
// It runs in the background (registration can take minutes) and
// returns at once; progress/outcome ride in the action status.
func (d *Daemon) RenewWarpKey(ctx context.Context, confirm bool) (AetherView, error) {
	if !d.aetherEntitled() {
		return d.AetherView(), errAetherEntitlement
	}
	if !d.isOff() {
		return d.AetherView(), errAetherConnected
	}
	if !confirm {
		return d.AetherView(), errors.New("confirmation_required: renewing the WARP key needs confirmation")
	}
	manager := d.aetherManager()
	if manager.OperationBusy() {
		return d.AetherView(), errors.New("aether_busy: another Aether operation is already running")
	}
	go func() {
		_ = manager.RenewWarpKey(context.Background(), confirm)
	}()
	// Give the goroutine a moment to publish "running" so the
	// caller's first poll does not read the previous idle state.
	for i := 0; i < 50 && !manager.OperationBusy(); i++ {
		time.Sleep(10 * time.Millisecond)
	}
	return d.AetherView(), nil
}

// StartEndpointScan is the settings page's endpoint scanner button:
// one pinned engine run with the endpoint(s) blanked; a found
// endpoint auto-saves through saveScannedAetherSettings.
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

// CancelAetherOperation cancels a running switch (connect or
// pencil save) promptly, without a rollback. The session ends
// stopped and fail-closed; the engine watcher turns the proxy off
// if this was its connect.
func (d *Daemon) CancelAetherOperation() AetherView {
	d.aetherManager().CancelOperation()
	return d.AetherView()
}

// aetherCancel stops any in-flight switch/scan/renew at once
// (disconnect, mode switch, entitlement loss, shutdown). It never
// waits for cleanup.
func (d *Daemon) aetherCancel() {
	d.aetherMu.Lock()
	m := d.aether
	d.aetherMu.Unlock()
	if m != nil {
		m.CancelAction()
		m.CancelOperation()
	}
}

// aetherStop cancels and stops the session (published stopped at
// once, cleanup bounded in the background).
func (d *Daemon) aetherStop() {
	d.aetherMu.Lock()
	m := d.aether
	d.aetherMu.Unlock()
	if m != nil {
		m.Stop()
	}
}

// saveScannedAetherSettings auto-saves a found scan endpoint into
// the stored pencil settings. The scan holds the session operation
// lock and only runs disconnected, so this bypasses the busy check
// in SetAetherSettings and never live-switches; if the core came on
// meanwhile the save is refused and the previous endpoint stays.
func (d *Daemon) saveScannedAetherSettings(cfg warp.AetherConfig) error {
	normalized, err := cfg.Normalize()
	if err != nil {
		return err
	}
	if !d.aetherEntitled() {
		return errAetherEntitlement
	}
	if !d.isOff() {
		return errAetherConnected
	}
	d.aetherSettingsMu.Lock()
	defer d.aetherSettingsMu.Unlock()
	d.mu.Lock()
	next := d.cfg
	next.Aether = normalized
	d.mu.Unlock()
	if err := next.Validate(); err != nil {
		return err
	}
	if err := config.Save(d.paths.Config, next); err != nil {
		return err
	}
	d.mu.Lock()
	d.cfg.Aether = normalized
	d.mu.Unlock()
	return nil
}

func (d *Daemon) startAetherEngine(cfg config.Config, ln net.Listener) (*proxyEngine, error) {
	if d.entitlementGate.Load() && !(d.entitlementOpen("connectCurrent") && d.entitlementOpen("connectPsiphon")) {
		_ = ln.Close()
		return nil, errors.New("entitlement_closed: this connection is not included in the current license")
	}
	manager := d.aetherManager()
	// A scan/renewal only runs while disconnected; connecting
	// cancels it instead of queueing behind it.
	manager.CancelAction()
	// The switch runs in the background: the engine (and its
	// fail-closed listener) exists at once, status answers during
	// the probe, and disconnect/mode-switch/entitlement loss cancel
	// the operation. watchAetherEngine follows the outcome.
	gen, err := manager.SwitchAsync(context.Background(), cfg.Aether, nil)
	if err != nil {
		_ = ln.Close()
		return nil, err
	}
	engine := &proxyEngine{
		cfg: cfg, statusFile: d.paths.Status, listener: ln,
		transport: "aether", startedAt: time.Now(),
		aetherStop: manager.Stop, aetherGeneration: gen,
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
	// Not connected until the session probe passes (watcher).
	engine.connected = false
	logx.Info("Aether engine starting listen=%s route=%s protocol=%s operation_gen=%d", ln.Addr().String(), cfg.Aether.Route, cfg.Aether.Protocol, gen)
	return engine, nil
}

// watchAetherEngine follows the session for one aether engine's
// whole life: probing/rolling-back shows Connecting, a passed
// probe shows Running and completes an explicit connect, and a
// failed/cancelled/dead session fails the connect (or, without an
// explicit attempt, retries the engine start after a pause, as the
// old synchronous start failure did). It reads only the lock-free
// session snapshot.
func (d *Daemon) watchAetherEngine(engine *proxyEngine) {
	manager := d.aetherManager()
	lastPhase := ""
	failedGen := uint64(0)
	for {
		if d.currentEngine() != engine || d.isOff() {
			return
		}
		select {
		case <-d.stop:
			return
		default:
		}
		status := manager.Status()
		switch {
		case status.Phase == "connected":
			if lastPhase != "connected" {
				engine.connected = true
				d.setState(PhaseRunning, "Proxy running", time.Time{})
				d.mu.Lock()
				attempt := d.connectAttempt
				d.mu.Unlock()
				if attempt != nil {
					d.markConnected(engine, attempt)
				}
				logx.Info("Aether engine connected operation_gen=%d", status.OperationGeneration)
			}
		case status.Busy || status.Phase == "starting" || status.Phase == "probing" || status.Phase == "rolling-back":
			if lastPhase != "busy" {
				engine.connected = false
				d.setState(PhaseStarting, "Connecting", time.Time{})
			}
		case status.Phase == "error" || status.Phase == "stopped":
			// Terminal for this operation. A stopped session with
			// no error is a plain stop (disconnect already
			// handled by the off/superseded checks above).
			if status.OperationGeneration != failedGen && status.ErrorCode != "" {
				failedGen = status.OperationGeneration
				engine.connected = false
				d.setState(PhaseError, "Connection failed: "+status.ErrorCode, time.Time{})
				d.mu.Lock()
				attempt := d.connectAttempt
				d.mu.Unlock()
				if attempt != nil {
					d.failConnect(attempt, proxy.FailureOther)
					return
				}
				if status.ErrorCode == "cancelled" {
					// The user cancelled this connect: off, not a
					// silent retry.
					d.setOn(false)
					return
				}
				// No explicit attempt (desktop auto-on): retry
				// the start after a pause, like the old
				// synchronous failure path.
				select {
				case <-d.stop:
					return
				case <-time.After(engineStartRetry):
				}
				if d.currentEngine() == engine && !d.isOff() {
					d.RequestRestart()
				}
				return
			}
		}
		if status.Phase == "connected" {
			lastPhase = "connected"
		} else if status.Busy {
			lastPhase = "busy"
		} else {
			lastPhase = status.Phase
		}
		select {
		case <-d.stop:
			return
		case <-time.After(250 * time.Millisecond):
		}
	}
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

// handleAetherAction runs the settings actions: renew-warp-key,
// scan-endpoints, cancel-scan, cancel-operation. Local token only
// via entitlementArea; entitlement is re-checked in the daemon
// methods.
func (s *dashboardServer) handleAetherAction(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Action  string            `json:"action"`
		Confirm bool              `json:"confirm"`
		Config  warp.AetherConfig `json:"config"`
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
		view, err = s.d.StartEndpointScan(warp.ScanRequest{Config: in.Config})
	case "cancel-scan", "cancel-action":
		view = s.d.CancelAetherAction()
	case "cancel-operation":
		view = s.d.CancelAetherOperation()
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
