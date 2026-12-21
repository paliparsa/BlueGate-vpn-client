package warp

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"sync"
	"time"
)

// PattNG-like actions for the Psiphon settings page: renew the WARP
// key and scan for an endpoint. Both are explicit, entitlement-gated,
// require a disconnected session (one identity, one engine), and never
// expose a key, the hidden preset link, or Psiphon config values.

type RenewalStatus struct {
	State     string `json:"state"` // idle|running|done|error|cancelled
	ErrorCode string `json:"error_code,omitempty"`
	UpdatedAt int64  `json:"updated_at,omitempty"` // unix ms
}

// ScanStatus is the endpoint scanner's state. The scan is one pinned
// engine run with the endpoint(s) blanked, so the engine scans and
// selects itself (the PattNG model); there is no candidate list, no
// progress count, and nothing to apply by hand — a found endpoint is
// saved automatically, and failure/cancel/not-found keeps the
// previous endpoint.
type ScanStatus struct {
	State         string `json:"state"` // idle|running|found|not-found|cancelled|error
	Endpoint      string `json:"endpoint,omitempty"`
	OuterEndpoint string `json:"outer_endpoint,omitempty"`
	InnerEndpoint string `json:"inner_endpoint,omitempty"`
	ErrorCode     string `json:"error_code,omitempty"`
	StartedAt     int64  `json:"started_at,omitempty"` // unix ms
	UpdatedAt     int64  `json:"updated_at,omitempty"` // unix ms
	ElapsedMS     int64  `json:"elapsed_ms,omitempty"`
}

type ActionStatus struct {
	RenewWarpKey  RenewalStatus `json:"renew_warp_key"`
	ScanEndpoints ScanStatus    `json:"scan_endpoints"`
}

func defaultActionStatus() ActionStatus {
	return ActionStatus{
		RenewWarpKey:  RenewalStatus{State: "idle"},
		ScanEndpoints: ScanStatus{State: "idle"},
	}
}

func (m *SessionManager) setRenewal(state, code string) {
	m.actionMu.Lock()
	m.actions.RenewWarpKey = RenewalStatus{State: state, ErrorCode: code, UpdatedAt: time.Now().UnixMilli()}
	m.actionMu.Unlock()
}

func (m *SessionManager) setScan(fn func(*ScanStatus)) {
	m.actionMu.Lock()
	fn(&m.actions.ScanEndpoints)
	m.actions.ScanEndpoints.UpdatedAt = time.Now().UnixMilli()
	if started := m.actions.ScanEndpoints.StartedAt; started > 0 {
		m.actions.ScanEndpoints.ElapsedMS = m.actions.ScanEndpoints.UpdatedAt - started
	}
	m.actionMu.Unlock()
}

// OperationBusy reports whether a switch/renew/scan is in flight.
// Lock-free for the switch half (the published snapshot), so asking
// never waits for a probe or rollback.
func (m *SessionManager) OperationBusy() bool {
	m.actionMu.Lock()
	busy := m.actions.RenewWarpKey.State == "running" || m.actions.ScanEndpoints.State == "running"
	m.actionMu.Unlock()
	if busy {
		return true
	}
	status := m.Status()
	return status.Busy || status.Phase == "starting" || status.Phase == "probing" || status.Phase == "rolling-back"
}

// CancelAction cancels a running scan/renewal, if any.
func (m *SessionManager) CancelAction() {
	m.actionMu.Lock()
	cancel := m.actionCancel
	m.actionMu.Unlock()
	if cancel != nil {
		cancel()
	}
}

var identityFiles = []string{
	"aether.toml",
	"aether-masque.toml",
	"aether-secondary.toml",
	"aether-masque-secondary.toml",
	"aether-masque-gool.toml",
}

func lastconnFiles() []string {
	out := make([]string, 0, len(identityFiles))
	for _, name := range identityFiles {
		out = append(out, strings.TrimSuffix(name, ".toml")+"-lastconn.toml")
	}
	return out
}

// registerAllIdentities runs the pinned engine's native registration
// for all five identities in dir and exits. Output is never surfaced
// (it can name device IDs); only a stable error code leaves here.
func (m *SessionManager) registerAllIdentities(ctx context.Context, dir string) error {
	bin, ok := Binary()
	if !ok {
		return &Error{Code: "engine_missing", Msg: "the WARP engine is not part of this build"}
	}
	if err := os.MkdirAll(dir, 0o700); err != nil {
		return err
	}
	_ = os.Chmod(dir, 0o700)
	cmd := exec.CommandContext(ctx, bin, "--register", "all")
	cmd.Dir = dir
	cmd.Env = engineEnv()
	cmd.WaitDelay = 5 * time.Second
	hideWindow(cmd)
	if err := cmd.Run(); err != nil {
		if ctx.Err() != nil {
			return ctx.Err()
		}
		return &Error{Code: "warp_key_register_failed", Msg: "registering a new WARP key failed"}
	}
	return nil
}

// RenewWarpKey registers fresh identities in a private temp folder and
// swaps them in only after registration succeeds. The old identity is
// preserved until the swap completes; any failure rolls back. Requires
// explicit confirmation and a disconnected session.
func (m *SessionManager) RenewWarpKey(ctx context.Context, confirm bool) error {
	if !confirm {
		return &Error{Code: "confirmation_required", Msg: "renewing the WARP key needs confirmation"}
	}
	if !m.entitledNow() {
		return &Error{Code: "entitlement_closed", Msg: "this connection is not included in the current license"}
	}
	if !m.opMu.TryLock() {
		return &Error{Code: "aether_busy", Msg: "another Aether operation is already running"}
	}
	defer m.opMu.Unlock()
	if !m.disconnected() {
		return &Error{Code: "aether_connected", Msg: "disconnect before renewing the WARP key"}
	}
	ctx, cancel := context.WithTimeout(ctx, 3*time.Minute)
	defer cancel()
	m.actionMu.Lock()
	m.actionCancel = cancel
	m.actionMu.Unlock()
	defer func() {
		m.actionMu.Lock()
		m.actionCancel = nil
		m.actionMu.Unlock()
	}()
	m.setRenewal("running", "")
	err := m.renewWarpKeyLocked(ctx)
	switch {
	case err == nil:
		m.setRenewal("done", "")
	case errors.Is(err, context.Canceled) || errors.Is(ctx.Err(), context.Canceled):
		m.setRenewal("cancelled", "cancelled")
	default:
		m.setRenewal("error", errorCode(err))
	}
	return err
}

func (m *SessionManager) renewWarpKeyLocked(ctx context.Context) error {
	if err := os.MkdirAll(m.dir, 0o700); err != nil {
		return err
	}
	_ = os.Chmod(m.dir, 0o700)
	suffix := make([]byte, 6)
	if _, err := rand.Read(suffix); err != nil {
		return err
	}
	tmpDir := filepath.Join(m.dir, ".renew-"+hex.EncodeToString(suffix))
	if err := os.MkdirAll(tmpDir, 0o700); err != nil {
		return err
	}
	defer os.RemoveAll(tmpDir)
	if err := m.registerFn(ctx, tmpDir); err != nil {
		return err
	}
	// Every identity the engine registered must be present and non-empty
	// before anything is swapped; a partial set keeps the old key.
	var fresh []string
	for _, name := range identityFiles {
		info, err := os.Stat(filepath.Join(tmpDir, name))
		if err == nil && info.Size() > 0 {
			fresh = append(fresh, name)
		}
	}
	if len(fresh) == 0 {
		return &Error{Code: "warp_key_register_failed", Msg: "registering a new WARP key failed"}
	}
	if ctx.Err() != nil {
		return ctx.Err()
	}
	backupDir := filepath.Join(tmpDir, "old")
	if err := os.MkdirAll(backupDir, 0o700); err != nil {
		return err
	}
	// Move old identities/lastconn aside, move fresh in, roll back on
	// any error so the previous working key is never lost.
	var movedOld, movedNew []string
	rollback := func() {
		for _, name := range movedNew {
			_ = os.Remove(filepath.Join(m.dir, name))
		}
		for _, name := range movedOld {
			_ = os.Rename(filepath.Join(backupDir, name), filepath.Join(m.dir, name))
		}
	}
	for _, name := range append(append([]string{}, identityFiles...), lastconnFiles()...) {
		src := filepath.Join(m.dir, name)
		if _, err := os.Stat(src); err != nil {
			continue
		}
		if err := os.Rename(src, filepath.Join(backupDir, name)); err != nil {
			rollback()
			return &Error{Code: "warp_key_swap_failed", Msg: "replacing the WARP key failed; the old key was kept"}
		}
		movedOld = append(movedOld, name)
	}
	for _, name := range fresh {
		dst := filepath.Join(m.dir, name)
		if err := os.Rename(filepath.Join(tmpDir, name), dst); err != nil {
			// Cross-device fallback: copy privately, then remove source.
			data, readErr := os.ReadFile(filepath.Join(tmpDir, name))
			if readErr != nil || writePrivate(dst, data) != nil {
				rollback()
				return &Error{Code: "warp_key_swap_failed", Msg: "replacing the WARP key failed; the old key was kept"}
			}
		}
		_ = os.Chmod(dst, 0o600)
		movedNew = append(movedNew, name)
	}
	// lastconn files were moved aside with the old identity and are
	// deleted with tmpDir: the new key starts with a fresh scan.
	return nil
}

// ScanRequest starts one endpoint scan from the saved settings.
type ScanRequest struct {
	Config AetherConfig `json:"config"`
}

// scanTimeoutCap bounds one scan run; the engine's own scan modes
// (thorough/ironclad) can legitimately take minutes.
const scanTimeoutCap = 8 * time.Minute

// SetScanSaver installs the auto-save hook for a found endpoint. The
// service saves through its config path (disconnected only, no live
// switch); without a saver the found endpoint is only published.
func (m *SessionManager) SetScanSaver(fn func(AetherConfig) error) {
	m.actionMu.Lock()
	m.scanSaveFn = fn
	m.actionMu.Unlock()
}

// scanConfig is the config one scan run launches: route warp, except
// psiphon-warp which keeps its Psiphon carrier like PattNG (the
// endpoint must work from inside Psiphon). Quick-reconnect off,
// and the endpoint(s) the scan is looking for blanked so the engine
// scans and selects itself. Everything else — scan mode, IP version,
// obfuscation, DNS, SNI, fragment, ECH, opener, NAT64,
// keepalive — is preserved from the saved settings. MASQUE/WG scan
// one endpoint; GOOL-classic/MIM scan both hops; WG-over-MASQUE scans
// the outer hop and keeps the inner endpoint.
func scanConfig(cfg AetherConfig) (AetherConfig, error) {
	out, err := cfg.Normalize()
	if err != nil {
		return AetherConfig{}, err
	}
	if out.Route != RoutePsiphonWarp {
		out.Route = RouteWarp
	}
	out.Common.QuickReconnect = false
	settings := out.settingsFor(out.Protocol)
	switch out.Protocol {
	case ProtocolGoolClassic, ProtocolMim:
		settings.OuterEndpoint = ""
		settings.InnerEndpoint = ""
	case ProtocolGool:
		settings.OuterEndpoint = ""
	default:
		settings.Endpoint = ""
	}
	out.setSettings(out.Protocol, settings)
	return out.Normalize()
}

// scanFound is the endpoint selection read from the scan engine's
// sanitized output so far.
type scanFound struct {
	endpoint string
	outer    string
	inner    string
}

func (f scanFound) complete(protocol string) bool {
	switch protocol {
	case ProtocolGoolClassic, ProtocolMim:
		return f.outer != "" && f.inner != "" && f.outer != f.inner
	case ProtocolGool:
		return f.outer != ""
	default:
		return f.endpoint != ""
	}
}

// applyFound returns cfg (the saved settings, route and all) with the
// found endpoint(s) in the protocol's pencil settings.
func applyFound(cfg AetherConfig, found scanFound) AetherConfig {
	out := cfg
	settings := out.settingsFor(out.Protocol)
	switch out.Protocol {
	case ProtocolGoolClassic, ProtocolMim:
		settings.OuterEndpoint = found.outer
		settings.InnerEndpoint = found.inner
	case ProtocolGool:
		settings.OuterEndpoint = found.outer
	default:
		settings.Endpoint = found.endpoint
	}
	out.setSettings(out.Protocol, settings)
	return out
}

var scanEndpointPattern = regexp.MustCompile(
	`\[[0-9a-fA-F:]+\]:[0-9]{1,5}|[0-9]{1,3}(?:\.[0-9]{1,3}){3}:[0-9]{1,5}`)

// validScanEndpoint is strict IP:port validation (IPv4 or bracketed
// IPv6, canonical form, port 1-65535). Anything else — a hostname, a
// zone, leading zeros, an exit address without a port — is rejected,
// so a misread log line can never be saved as an endpoint.
func validScanEndpoint(value string) (string, bool) {
	host, portText, err := net.SplitHostPort(value)
	if err != nil || strings.Contains(host, "%") {
		return "", false
	}
	ip := net.ParseIP(host)
	if ip == nil {
		return "", false
	}
	if len(portText) > 1 && portText[0] == '0' {
		return "", false
	}
	port, err := strconv.Atoi(portText)
	if err != nil || port < 1 || port > 65535 {
		return "", false
	}
	if strings.Contains(host, ":") {
		// IPv6: canonical compressed form only.
		return net.JoinHostPort(ip.String(), portText), true
	}
	if ip.String() != host {
		return "", false // leading zeros and other non-canonical IPv4
	}
	return value, true
}

// parseScanLine reads one sanitized engine line into found. Only a
// line that names a selection ("using cloudflare edge", "selected",
// "chosen") and carries exactly one strict IP:port counts; for the
// two-hop protocols the line must also name the hop (outer/inner), so
// an unlabeled address is never guessed into a slot. Ambiguous or
// invalid lines change nothing. Returns whether found changed.
func parseScanLine(protocol, line string, found *scanFound) bool {
	lower := strings.ToLower(line)
	if !strings.Contains(lower, "using cloudflare edge") &&
		!strings.Contains(lower, "selected") &&
		!strings.Contains(lower, "chosen") {
		return false
	}
	matches := scanEndpointPattern.FindAllString(line, -1)
	if len(matches) != 1 {
		return false
	}
	endpoint, ok := validScanEndpoint(matches[0])
	if !ok {
		return false
	}
	outer := strings.Contains(lower, "outer")
	inner := strings.Contains(lower, "inner")
	if outer && inner {
		return false
	}
	var slot *string
	switch protocol {
	case ProtocolGoolClassic, ProtocolMim:
		switch {
		case outer:
			slot = &found.outer
		case inner:
			slot = &found.inner
		default:
			return false // which hop is unknowable; never guess
		}
	case ProtocolGool:
		if inner {
			return false // the inner endpoint is preserved, not scanned
		}
		slot = &found.outer
	default:
		if outer || inner {
			return false
		}
		slot = &found.endpoint
	}
	if *slot == endpoint {
		return false
	}
	*slot = endpoint
	return true
}

// StartEndpointScan starts one scan in the background and returns at
// once; state rides in Status. Disconnected and entitled only, one
// scan at a time (opMu), 8-minute outer cap, cancellable through
// CancelAction (which kills the engine tree).
func (m *SessionManager) StartEndpointScan(req ScanRequest) (ActionStatus, error) {
	cfg, err := req.Config.Normalize()
	if err != nil {
		return m.Status().Actions, err
	}
	if !m.entitledNow() {
		return m.Status().Actions, &Error{Code: "entitlement_closed", Msg: "this connection is not included in the current license"}
	}
	if !m.opMu.TryLock() {
		return m.Status().Actions, &Error{Code: "aether_busy", Msg: "another Aether operation is already running"}
	}
	if !m.disconnected() {
		m.opMu.Unlock()
		return m.Status().Actions, &Error{Code: "aether_connected", Msg: "disconnect before scanning endpoints"}
	}
	timeout := m.scanTimeout
	if timeout <= 0 {
		timeout = scanTimeoutCap
	}
	userCtx, userCancel := context.WithCancel(context.Background())
	ctx, cancel := context.WithTimeout(userCtx, timeout)
	m.actionMu.Lock()
	m.actionCancel = userCancel
	m.actionMu.Unlock()
	m.setScan(func(s *ScanStatus) {
		*s = ScanStatus{State: "running", StartedAt: time.Now().UnixMilli()}
	})
	go func() {
		defer m.opMu.Unlock()
		defer cancel()
		defer userCancel()
		defer func() {
			m.actionMu.Lock()
			m.actionCancel = nil
			m.actionMu.Unlock()
		}()
		m.runEndpointScan(userCtx, ctx, cfg)
	}()
	return m.Status().Actions, nil
}

// runEndpointScan is the one pinned engine run. A selection is only
// accepted once real traffic probes through the scan SOCKS; then the
// endpoint(s) auto-save. Engine exit, the cap, or a cancel keep the
// previous endpoint.
func (m *SessionManager) runEndpointScan(userCtx, ctx context.Context, cfg AetherConfig) {
	finish := func(state, code string, found scanFound) {
		m.setScan(func(s *ScanStatus) {
			s.State, s.ErrorCode = state, code
			s.Endpoint, s.OuterEndpoint, s.InnerEndpoint = found.endpoint, found.outer, found.inner
		})
	}
	scanCfg, err := scanConfig(cfg)
	if err != nil {
		finish("error", errorCode(err), scanFound{})
		return
	}
	bind, err := pickPort()
	if err != nil {
		finish("error", "engine_start_failed", scanFound{})
		return
	}
	opts := LaunchOptions{BindAddr: bind, HelperPath: HelperPath(), StateDir: m.dir}
	if scanCfg.UsesPsiphon() {
		m.mu.Lock()
		provider := m.provider
		m.mu.Unlock()
		ac, err := resolveConfig(provider)
		if err != nil {
			finish("error", errorCode(err), scanFound{})
			return
		}
		configPath, entriesPath, err := writeAuthorizedFiles(filepath.Join(m.dir, "authorized"), ac)
		if err != nil {
			finish("error", errorCode(err), scanFound{})
			return
		}
		defer os.Remove(configPath)
		if entriesPath != "" {
			defer os.Remove(entriesPath)
		}
		opts.ConfigPath, opts.ServerEntries = configPath, entriesPath
		if cp := CapabilityPath(); cp != "" {
			if _, err := os.Stat(cp); err == nil {
				opts.CapabilityPath = cp
			}
		}
	}
	launch, err := BuildLaunch(scanCfg, opts)
	if err != nil {
		finish("error", errorCode(err), scanFound{})
		return
	}
	if err := os.MkdirAll(m.dir, 0o700); err != nil {
		finish("error", "engine_start_failed", scanFound{})
		return
	}
	_ = os.Chmod(m.dir, 0o700)

	var mu sync.Mutex
	var found scanFound
	version := 0
	exited := make(chan struct{})
	var exitOnce sync.Once
	proc, err := m.starter(launch, m.dir, func(line string) {
		clean := SanitizeLogLine(line)
		if clean == "" {
			return
		}
		mu.Lock()
		if parseScanLine(cfg.Protocol, clean, &found) {
			version++
		}
		mu.Unlock()
	}, func() { exitOnce.Do(func() { close(exited) }) })
	if err != nil {
		finish("error", "engine_start_failed", scanFound{})
		return
	}
	// Cancel, timeout, found, not-found: every exit kills the whole
	// engine tree (helper included) before opMu is released.
	defer killWaitBounded(proc, m.killWaitBound())

	every := m.probeEvery
	if every <= 0 {
		every = 500 * time.Millisecond
	}
	ticker := time.NewTicker(every)
	defer ticker.Stop()
	for {
		select {
		case <-ctx.Done():
			mu.Lock()
			current := found
			mu.Unlock()
			if userCtx.Err() != nil {
				finish("cancelled", "cancelled", current)
			} else {
				finish("not-found", "scan_timeout", current)
			}
			return
		case <-exited:
			mu.Lock()
			current := found
			mu.Unlock()
			finish("not-found", "scan_not_found", current)
			return
		case <-ticker.C:
		}

		mu.Lock()
		current, seenVersion := found, version
		mu.Unlock()
		if !current.complete(cfg.Protocol) {
			continue
		}
		probeCtx, probeCancel := context.WithTimeout(ctx, 8*time.Second)
		_, probeErr := m.probe(probeCtx, launch.ExitAddr)
		probeCancel()
		if probeErr != nil || ctx.Err() != nil {
			continue // not carrying traffic yet; the cap/cancel decides
		}
		mu.Lock()
		unchanged := version == seenVersion
		mu.Unlock()
		if !unchanged {
			continue // selection moved during the probe; re-verify it
		}
		saved, err := applyFound(cfg, current).Normalize()
		if err != nil {
			finish("error", errorCode(err), current)
			return
		}
		m.actionMu.Lock()
		saver := m.scanSaveFn
		m.actionMu.Unlock()
		if saver != nil {
			if err := saver(saved); err != nil {
				finish("error", "scan_save_failed", current)
				return
			}
		}
		finish("found", "", current)
		return
	}
}
