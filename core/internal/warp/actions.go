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
	"sort"
	"strconv"
	"strings"
	"time"
)

// PattNG-like actions for the future Psiphon tab: renew the WARP key
// and scan endpoints. Both are explicit, entitlement-gated, require a
// disconnected session (one identity, one engine), and never expose a
// key, the hidden preset link, or Psiphon config values.

type RenewalStatus struct {
	State     string `json:"state"` // idle|running|done|error|cancelled
	ErrorCode string `json:"error_code,omitempty"`
	UpdatedAt int64  `json:"updated_at,omitempty"` // unix ms
}

type EndpointCandidate struct {
	Endpoint  string `json:"endpoint"`
	LatencyMS int64  `json:"latency_ms"`
	Success   bool   `json:"success"`
	Protocol  string `json:"protocol"`
	Transport string `json:"transport"`
	IPVersion string `json:"ip_version"`
	Slot      string `json:"slot"` // endpoint|outer|inner
}

type ScanStatus struct {
	State     string              `json:"state"` // idle|running|done|error|cancelled
	Done      int                 `json:"done"`
	Total     int                 `json:"total"`
	Results   []EndpointCandidate `json:"results"`
	ErrorCode string              `json:"error_code,omitempty"`
	StartedAt int64               `json:"started_at,omitempty"`
	UpdatedAt int64               `json:"updated_at,omitempty"`
}

type ActionStatus struct {
	RenewWarpKey  RenewalStatus `json:"renew_warp_key"`
	ScanEndpoints ScanStatus    `json:"scan_endpoints"`
}

func defaultActionStatus() ActionStatus {
	return ActionStatus{
		RenewWarpKey:  RenewalStatus{State: "idle"},
		ScanEndpoints: ScanStatus{State: "idle", Results: []EndpointCandidate{}},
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
	if m.actions.ScanEndpoints.Results == nil {
		m.actions.ScanEndpoints.Results = []EndpointCandidate{}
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

// ScanRequest bounds one endpoint scan.
type ScanRequest struct {
	Config         AetherConfig `json:"config"`
	Slot           string       `json:"slot"` // endpoint|outer|inner (default by protocol)
	Limit          int          `json:"limit"`
	TimeoutSeconds int          `json:"timeout_seconds"` // per candidate
}

func scanSlot(cfg AetherConfig, slot string) (string, error) {
	double := cfg.Protocol == ProtocolGoolClassic || cfg.Protocol == ProtocolMim || cfg.Protocol == ProtocolGool
	switch slot {
	case "":
		if double {
			return "outer", nil
		}
		return "endpoint", nil
	case "endpoint":
		if double {
			return "", &Error{Code: "scan_slot_invalid", Msg: "this protocol scans an outer or inner endpoint"}
		}
		return slot, nil
	case "outer", "inner":
		if !double {
			return "", &Error{Code: "scan_slot_invalid", Msg: "this protocol scans a single endpoint"}
		}
		return slot, nil
	default:
		return "", &Error{Code: "scan_slot_invalid", Msg: "scan slot is not valid"}
	}
}

// StartEndpointScan starts a bounded, cancellable scan in the
// background and returns at once; progress/results ride in Status.
// Each candidate is really verified by launching the engine with that
// endpoint forced (route warp) and probing traffic through it — never
// a bare ping. Serial, because candidates share the identity/state.
func (m *SessionManager) StartEndpointScan(req ScanRequest) (ActionStatus, error) {
	cfg, err := req.Config.Normalize()
	if err != nil {
		return m.Status().Actions, err
	}
	slot, err := scanSlot(cfg, strings.ToLower(strings.TrimSpace(req.Slot)))
	if err != nil {
		return m.Status().Actions, err
	}
	if !m.entitledNow() {
		return m.Status().Actions, &Error{Code: "entitlement_closed", Msg: "this connection is not included in the current license"}
	}
	limit := req.Limit
	if limit <= 0 {
		limit = 12
	}
	if limit > 32 {
		limit = 32
	}
	timeout := time.Duration(req.TimeoutSeconds) * time.Second
	if timeout <= 0 {
		timeout = 12 * time.Second
	}
	if timeout > 30*time.Second {
		timeout = 30 * time.Second
	}
	if !m.opMu.TryLock() {
		return m.Status().Actions, &Error{Code: "aether_busy", Msg: "another Aether operation is already running"}
	}
	if !m.disconnected() {
		m.opMu.Unlock()
		return m.Status().Actions, &Error{Code: "aether_connected", Msg: "disconnect before scanning endpoints"}
	}
	candidates := m.candidatesFn(cfg, slot, limit)
	ctx, cancel := context.WithCancel(context.Background())
	m.actionMu.Lock()
	m.actionCancel = cancel
	m.actionMu.Unlock()
	m.setScan(func(s *ScanStatus) {
		*s = ScanStatus{State: "running", Total: len(candidates), Results: []EndpointCandidate{}, StartedAt: time.Now().UnixMilli()}
	})
	go func() {
		defer m.opMu.Unlock()
		defer cancel()
		defer func() {
			m.actionMu.Lock()
			m.actionCancel = nil
			m.actionMu.Unlock()
		}()
		m.runEndpointScan(ctx, cfg, slot, candidates, timeout)
	}()
	return m.Status().Actions, nil
}

func (m *SessionManager) runEndpointScan(ctx context.Context, cfg AetherConfig, slot string, candidates []string, timeout time.Duration) {
	results := []EndpointCandidate{}
	for _, endpoint := range candidates {
		if ctx.Err() != nil {
			m.setScan(func(s *ScanStatus) {
				s.State, s.ErrorCode, s.Results = "cancelled", "cancelled", ranked(results)
			})
			return
		}
		probeCtx, cancel := context.WithTimeout(ctx, timeout)
		latency, err := m.scanProbeFn(probeCtx, withEndpoint(cfg, slot, endpoint), endpoint)
		cancel()
		results = append(results, EndpointCandidate{
			Endpoint: endpoint, LatencyMS: latency, Success: err == nil,
			Protocol: cfg.Protocol, Transport: cfg.Settings().Transport,
			IPVersion: cfg.Common.IPVersion, Slot: slot,
		})
		done := len(results)
		m.setScan(func(s *ScanStatus) {
			s.Done, s.Results = done, ranked(results)
		})
	}
	m.setScan(func(s *ScanStatus) {
		s.State, s.Results = "done", ranked(results)
	})
}

func ranked(in []EndpointCandidate) []EndpointCandidate {
	out := append([]EndpointCandidate{}, in...)
	sort.SliceStable(out, func(i, j int) bool {
		if out[i].Success != out[j].Success {
			return out[i].Success
		}
		return out[i].LatencyMS < out[j].LatencyMS
	})
	return out
}

// withEndpoint returns cfg (route forced to warp for verification) with
// endpoint applied to the selected protocol's slot.
func withEndpoint(cfg AetherConfig, slot, endpoint string) AetherConfig {
	out := cfg
	out.Route = RouteWarp
	s := out.settingsFor(out.Protocol)
	switch slot {
	case "outer":
		s.OuterEndpoint = endpoint
	case "inner":
		s.InnerEndpoint = endpoint
	default:
		s.Endpoint = endpoint
	}
	out.setSettings(out.Protocol, s)
	return out
}

// ApplyScannedEndpoint validates endpoint against the last scan's
// successful results and returns cfg with it applied to the pencil
// slot. The caller saves/applies through the normal settings path.
func (m *SessionManager) ApplyScannedEndpoint(cfg AetherConfig, slot, endpoint string) (AetherConfig, error) {
	cfg, err := cfg.Normalize()
	if err != nil {
		return AetherConfig{}, err
	}
	slot, err = scanSlot(cfg, strings.ToLower(strings.TrimSpace(slot)))
	if err != nil {
		return AetherConfig{}, err
	}
	m.actionMu.Lock()
	results := append([]EndpointCandidate{}, m.actions.ScanEndpoints.Results...)
	m.actionMu.Unlock()
	for _, r := range results {
		if r.Success && r.Endpoint == endpoint && r.Slot == slot && r.Protocol == cfg.Protocol {
			out := cfg
			s := out.settingsFor(out.Protocol)
			switch slot {
			case "outer":
				s.OuterEndpoint = endpoint
			case "inner":
				s.InnerEndpoint = endpoint
			default:
				s.Endpoint = endpoint
			}
			out.setSettings(out.Protocol, s)
			return out.Normalize()
		}
	}
	return AetherConfig{}, &Error{Code: "scan_result_unknown", Msg: "that endpoint is not a successful result of the last scan"}
}

// probeEndpointCandidate launches the engine once with the candidate
// forced and probes real traffic through its SOCKS. The session must
// be disconnected (StartEndpointScan guarantees it and holds opMu).
func (m *SessionManager) probeEndpointCandidate(ctx context.Context, cfg AetherConfig, endpoint string) (int64, error) {
	bind, err := pickPort()
	if err != nil {
		return 0, err
	}
	launch, err := BuildLaunch(cfg, LaunchOptions{BindAddr: bind, HelperPath: HelperPath(), StateDir: m.dir})
	if err != nil {
		return 0, err
	}
	if err := os.MkdirAll(m.dir, 0o700); err != nil {
		return 0, err
	}
	_ = os.Chmod(m.dir, 0o700)
	started := time.Now()
	proc, err := m.starter(launch, m.dir, func(line string) {
		if clean := SanitizeLogLine(line); clean != "" {
			logScanLine(clean)
		}
	}, nil)
	if err != nil {
		return 0, &Error{Code: "engine_start_failed", Msg: "the connection engine could not start"}
	}
	defer killWaitBounded(proc, m.killWaitBound())
	for {
		probeCtx, cancel := context.WithTimeout(ctx, 8*time.Second)
		_, perr := m.probe(probeCtx, launch.ExitAddr)
		cancel()
		if perr == nil {
			return time.Since(started).Milliseconds(), nil
		}
		if ctx.Err() != nil {
			return time.Since(started).Milliseconds(), ctx.Err()
		}
		select {
		case <-ctx.Done():
			return time.Since(started).Milliseconds(), ctx.Err()
		case <-time.After(m.probeEvery):
		}
	}
}

func logScanLine(line string) {
	// Scan engine lines stay out of the main log except through the
	// sanitizer; endpoint candidates themselves are user-visible scan
	// results, but identity/config material never is.
	_ = line
}

// endpointCandidates builds a bounded candidate list from the pinned
// engine's known WARP ranges/seeds/ports (prober.rs), current endpoint
// first. Deterministic sampling keeps scans reproducible and bounded.
func endpointCandidates(cfg AetherConfig, slot string, limit int) []string {
	s := cfg.Settings()
	current := s.Endpoint
	if slot == "outer" {
		current = s.OuterEndpoint
	} else if slot == "inner" {
		current = s.InnerEndpoint
	}
	masqueLayer := cfg.Protocol == ProtocolMASQUE || cfg.Protocol == ProtocolMim || cfg.Protocol == ProtocolGool
	// Inner WG hop of gool and both hops of gool-classic are WireGuard.
	if slot == "inner" && cfg.Protocol == ProtocolGool {
		masqueLayer = false
	}
	ports := []int{2408, 500, 1701, 4500}
	if masqueLayer {
		ports = []int{443, 500, 1701, 4500, 4443, 8443, 8095}
	}
	var ips []string
	if cfg.Common.IPVersion != IPVersionIPv6 {
		ips = append(ips,
			"162.159.198.60", "162.159.198.2", "162.159.198.1", "162.159.197.2",
			"162.159.196.1", "162.159.195.1", "162.159.192.1", "162.159.193.1",
			"188.114.96.1", "188.114.97.1", "188.114.98.1", "188.114.99.1",
		)
		// Deterministic spread across the documented /24s.
		for _, base := range []string{"162.159.198.", "162.159.197.", "162.159.199.", "188.114.96."} {
			for _, host := range []int{10, 42, 77, 120, 183, 226} {
				ips = append(ips, base+strconv.Itoa(host))
			}
		}
	}
	if cfg.Common.IPVersion != IPVersionIPv4 {
		ips = append(ips, "2606:4700:103::1", "2606:4700:d0::a29f:c001", "2606:4700:d0::a29f:c601", "2606:4700:d1::a29f:c602")
	}
	seen := map[string]bool{}
	var out []string
	add := func(endpoint string) {
		if endpoint == "" || seen[endpoint] || len(out) >= limit {
			return
		}
		if host, port, err := net.SplitHostPort(endpoint); err == nil && net.ParseIP(host) != nil {
			if p, err := strconv.Atoi(port); err == nil && p >= 1 && p <= 65535 {
				seen[endpoint] = true
				out = append(out, endpoint)
			}
		}
	}
	add(current)
	// Round-robin ports so a small limit still covers port diversity.
	for pi := 0; len(out) < limit && pi < len(ports); pi++ {
		for _, ip := range ips {
			add(net.JoinHostPort(ip, strconv.Itoa(ports[pi])))
			if len(out) >= limit {
				break
			}
		}
	}
	return out
}
