package warp

import (
	"bufio"
	"context"
	"encoding/json"
	"errors"
	"io"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"sync"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
	socksproxy "golang.org/x/net/proxy"
)

// SessionStatus is the internal status a later UI renders. It never
// carries config values, paths, or server addresses.
type SessionStatus struct {
	Phase             string       `json:"phase"` // stopped|starting|probing|connected|rolling-back|error
	Route             string       `json:"route,omitempty"`
	Protocol          string       `json:"protocol,omitempty"`
	DesiredGeneration uint64       `json:"desired_generation"`
	AppliedGeneration uint64       `json:"applied_generation"`
	Identity          string       `json:"identity,omitempty"`
	RequestedRegion   string       `json:"requested_region,omitempty"`
	AvailableRegions  []string     `json:"available_regions,omitempty"`
	ActualRegion      string       `json:"actual_region,omitempty"`         // probed exit country, "" = unknown
	PsiphonSource     string       `json:"psiphon_config_source,omitempty"` // public-bootstrap|dedicated, never values
	Preset            string       `json:"preset,omitempty"`
	ErrorCode         string       `json:"error_code,omitempty"`
	Actions           ActionStatus `json:"actions"`
	ExitAddr          string       `json:"-"` // loopback SOCKS of the final exit, core-internal
}

// UDPAllowed is the fail-closed UDP policy: WARP carries UDP; Psiphon
// routes carry only DNS (converted inside the tunnel), everything else
// (QUIC, calls, games) is dropped, never sent direct.
func UDPAllowed(cfg AetherConfig, port int) bool {
	if cfg.Route == RouteWarp {
		return true
	}
	return port == 53
}

type runningProcess interface {
	Kill()
	Wait() error
}

type processStarter func(launch Launch, dir string, onLine func(string)) (runningProcess, error)

// SessionManager owns the Aether process for the aether engine mode:
// generation switch with probe and rollback, fail-closed while switching
// (ExitAddr is empty until the candidate really carries traffic).
type SessionManager struct {
	mu           sync.Mutex
	opMu         sync.Mutex // serializes switch / renew / scan (one identity, one engine)
	dir          string
	provider     AuthorizedProvider
	starter      processStarter
	probe        func(ctx context.Context, exitAddr string) (string, error)
	probeEvery   time.Duration
	probeTimeout time.Duration // test override; 0 = route default
	registerFn   func(ctx context.Context, dir string) error
	scanProbeFn  func(ctx context.Context, cfg AetherConfig, endpoint string) (int64, error)
	candidatesFn func(cfg AetherConfig, slot string, limit int) []string

	generation uint64
	applied    *AetherConfig
	desired    *AetherConfig
	proc       runningProcess
	status     SessionStatus
	entitled   bool
	cleanup    []string

	actionMu     sync.Mutex
	actions      ActionStatus
	actionCancel context.CancelFunc
	switchCancel context.CancelFunc
}

func NewSessionManager(dir string, provider AuthorizedProvider) *SessionManager {
	m := &SessionManager{
		dir: dir, provider: provider, starter: startEngineProcess,
		probe: probeExit, probeEvery: 500 * time.Millisecond, entitled: true,
		status:  SessionStatus{Phase: "stopped", Preset: DefaultPresetName},
		actions: defaultActionStatus(),
	}
	m.status.AvailableRegions = loadAvailableRegions(dir)
	m.registerFn = m.registerAllIdentities
	m.scanProbeFn = m.probeEndpointCandidate
	m.candidatesFn = endpointCandidates
	return m
}

// SetProvider installs a future dedicated-config provider; nil keeps
// the public bootstrap. A provider returning
// ErrAuthorizedConfigMissing also falls back to public bootstrap.
func (m *SessionManager) SetProvider(provider AuthorizedProvider) {
	m.mu.Lock()
	m.provider = provider
	m.mu.Unlock()
}

// SetEntitled records the connectPsiphon gate; losing it stops the
// session at once (all three routes share the gate).
func (m *SessionManager) SetEntitled(open bool) {
	m.mu.Lock()
	m.entitled = open
	m.mu.Unlock()
	if !open {
		m.Stop()
	}
}

func (m *SessionManager) Status() SessionStatus {
	m.mu.Lock()
	status := m.status
	m.mu.Unlock()
	m.actionMu.Lock()
	status.Actions = m.actions
	m.actionMu.Unlock()
	return status
}

// DesiredConfig is the last settings handed to Switch, or the hidden
// default preset before any switch.
func (m *SessionManager) DesiredConfig() AetherConfig {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.desired != nil {
		return *m.desired
	}
	if m.applied != nil {
		return *m.applied
	}
	return DefaultAetherConfig()
}

func (m *SessionManager) entitledNow() bool {
	m.mu.Lock()
	defer m.mu.Unlock()
	return m.entitled
}

func (m *SessionManager) disconnected() bool {
	m.mu.Lock()
	defer m.mu.Unlock()
	return m.proc == nil && m.status.Phase != "connected" && m.status.Phase != "starting" && m.status.Phase != "probing"
}

// ExitAddr is the final-exit SOCKS while connected, "" otherwise
// (fail-closed: callers must not fall back to direct).
func (m *SessionManager) ExitAddr() string {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.status.Phase != "connected" {
		return ""
	}
	return m.status.ExitAddr
}

// Switch applies cfg: candidate first, probe, rollback to the previous
// working config on failure. Serial: two engines never share the state
// directory or identity.
func (m *SessionManager) Switch(ctx context.Context, cfg AetherConfig) error {
	cfg, err := cfg.Normalize()
	if err != nil {
		return err
	}
	if !m.opMu.TryLock() {
		return &Error{Code: "aether_busy", Msg: "another Aether operation is already running"}
	}
	defer m.opMu.Unlock()
	ctx, cancel := context.WithCancel(ctx)
	m.actionMu.Lock()
	m.switchCancel = cancel
	m.actionMu.Unlock()
	defer func() {
		cancel()
		m.actionMu.Lock()
		m.switchCancel = nil
		m.actionMu.Unlock()
	}()
	m.mu.Lock()
	defer m.mu.Unlock()
	if !m.entitled {
		return &Error{Code: "entitlement_closed", Msg: "this connection is not included in the current license"}
	}
	m.generation++
	gen := m.generation
	prev := m.applied
	desired := cfg
	m.desired = &desired
	m.stopLocked()
	m.status = SessionStatus{Phase: "starting", Route: cfg.Route, Protocol: cfg.Protocol,
		DesiredGeneration: gen, RequestedRegion: cfg.PsiphonRegion, Identity: cfg.IdentityHash(), Preset: DefaultPresetName,
		AvailableRegions: m.status.AvailableRegions}
	if err := m.startLocked(ctx, cfg, gen); err != nil {
		if prev != nil {
			m.status.Phase = "rolling-back"
			if rbErr := m.startLocked(ctx, *prev, gen); rbErr == nil {
				m.status.ErrorCode = errorCode(err)
				return err
			}
		}
		m.status.Phase = "error"
		m.status.ErrorCode = errorCode(err)
		m.status.ExitAddr = ""
		return err
	}
	return nil
}

func (m *SessionManager) startLocked(ctx context.Context, cfg AetherConfig, gen uint64) error {
	bind, err := pickPort()
	if err != nil {
		return err
	}
	opts := LaunchOptions{BindAddr: bind, HelperPath: HelperPath(), StateDir: m.dir}
	if cfg.UsesPsiphon() {
		ac, err := resolveConfig(m.provider)
		if err != nil {
			return err
		}
		m.status.PsiphonSource = string(ac.Source)
		configPath, entriesPath, err := writeAuthorizedFiles(filepath.Join(m.dir, "authorized"), ac)
		if err != nil {
			return err
		}
		m.cleanup = append(m.cleanup, configPath)
		if entriesPath != "" {
			m.cleanup = append(m.cleanup, entriesPath)
		}
		opts.ConfigPath, opts.ServerEntries = configPath, entriesPath
		if cfg.Route == RouteWarpPsiphon {
			if opts.PsiphonBind, err = pickPort(); err != nil {
				return err
			}
		}
		if cp := CapabilityPath(); cp != "" {
			if _, err := os.Stat(cp); err == nil {
				opts.CapabilityPath = cp
			}
		}
	}
	launch, err := BuildLaunch(cfg, opts)
	if err != nil {
		return err
	}
	if err := os.MkdirAll(m.dir, 0o700); err != nil {
		return err
	}
	_ = os.Chmod(m.dir, 0o700)
	regions := []string{}
	proc, err := m.starter(launch, m.dir, func(line string) {
		if r := parseAvailableRegions(line); len(r) > 0 {
			regions = r
		}
		if clean := SanitizeLogLine(line); clean != "" {
			logx.Debug("AETHER: %s", clean)
		}
	})
	if err != nil {
		return &Error{Code: "engine_start_failed", Msg: "the connection engine could not start"}
	}
	m.proc = proc
	m.status.Phase = "probing"
	timeout := 130 * time.Second
	if m.probeTimeout > 0 {
		timeout = m.probeTimeout
	} else if cfg.UsesPsiphon() {
		timeout = time.Duration(cfg.Psiphon.ReadyTimeoutSeconds) * time.Second
	}
	deadline := time.Now().Add(timeout)
	var lastErr error
	for {
		probeCtx, cancel := context.WithTimeout(ctx, 10*time.Second)
		country, perr := m.probe(probeCtx, launch.ExitAddr)
		cancel()
		if perr == nil {
			applied := cfg
			m.applied = &applied
			m.status.Phase = "connected"
			m.status.AppliedGeneration = gen
			m.status.ExitAddr = launch.ExitAddr
			m.status.ActualRegion = country
			if len(regions) > 0 {
				m.status.AvailableRegions = regions
				saveAvailableRegions(m.dir, regions)
			}
			m.status.ErrorCode = ""
			return nil
		}
		lastErr = perr
		if time.Now().After(deadline) || ctx.Err() != nil {
			break
		}
		select {
		case <-ctx.Done():
		case <-time.After(m.probeEvery):
		}
		if ctx.Err() != nil {
			break
		}
	}
	proc.Kill()
	_ = proc.Wait()
	m.proc = nil
	_ = lastErr
	return &Error{Code: "connection_probe_failed", Msg: "the connection did not carry traffic"}
}

// Stop ends the session, cancels a running scan/renewal, and removes
// authorized files.
func (m *SessionManager) Stop() {
	m.CancelAction()
	m.actionMu.Lock()
	if m.switchCancel != nil {
		m.switchCancel()
	}
	m.actionMu.Unlock()
	m.opMu.Lock()
	defer m.opMu.Unlock()
	m.mu.Lock()
	defer m.mu.Unlock()
	m.stopLocked()
	m.applied = nil
	m.status = SessionStatus{Phase: "stopped", DesiredGeneration: m.generation, Preset: DefaultPresetName,
		AvailableRegions: m.status.AvailableRegions}
}

func (m *SessionManager) stopLocked() {
	if m.proc != nil {
		m.proc.Kill()
		_ = m.proc.Wait()
		m.proc = nil
	}
	for _, p := range m.cleanup {
		_ = os.Remove(p)
	}
	m.cleanup = nil
	if m.status.Phase == "connected" {
		m.status.Phase = "stopped"
		m.status.ExitAddr = ""
	}
}

func errorCode(err error) string {
	var e *Error
	if errors.As(err, &e) {
		return e.Code
	}
	return "connection_failed"
}

var regionsLine = regexp.MustCompile(`psiphon can leave from: ([A-Z ]+)`)

// The last available Psiphon regions survive restarts in their own
// small file in the session directory: country codes only, never
// config values, so the country page is not empty before the first
// connect of a later run. Anything unreadable or invalid reads as
// "not known yet".
const availableRegionsFile = "available-regions.json"

func loadAvailableRegions(dir string) []string {
	data, err := os.ReadFile(filepath.Join(dir, availableRegionsFile))
	if err != nil {
		return nil
	}
	var saved struct {
		Regions []string `json:"regions"`
	}
	if json.Unmarshal(data, &saved) != nil {
		return nil
	}
	var out []string
	seen := map[string]bool{}
	for _, r := range saved.Regions {
		if validCountry(r) && !seen[r] {
			seen[r] = true
			out = append(out, r)
		}
	}
	return out
}

func saveAvailableRegions(dir string, regions []string) {
	var clean []string
	seen := map[string]bool{}
	for _, r := range regions {
		if validCountry(r) && !seen[r] {
			seen[r] = true
			clean = append(clean, r)
		}
	}
	if len(clean) == 0 {
		return
	}
	data, err := json.Marshal(struct {
		Regions []string `json:"regions"`
	}{Regions: clean})
	if err != nil {
		return
	}
	if os.MkdirAll(dir, 0o700) != nil {
		return
	}
	_ = os.Chmod(dir, 0o700)
	tmp := filepath.Join(dir, availableRegionsFile+".tmp")
	if os.WriteFile(tmp, data, 0o600) != nil {
		return
	}
	if os.Rename(tmp, filepath.Join(dir, availableRegionsFile)) != nil {
		_ = os.Remove(tmp)
	}
}

func parseAvailableRegions(line string) []string {
	m := regionsLine.FindStringSubmatch(line)
	if m == nil {
		return nil
	}
	var out []string
	seen := map[string]bool{}
	for _, f := range strings.Fields(m[1]) {
		if validCountry(f) && !seen[f] {
			seen[f] = true
			out = append(out, f)
		}
	}
	return out
}

var sensitiveLog = regexp.MustCompile(`(?i)sponsor|propagation|server.?entr|psiphon-authorized|reached a server at|config.*\.json`)

// SanitizeLogLine drops lines that could carry identity/config/server
// material; "" means drop.
func SanitizeLogLine(line string) string {
	if sensitiveLog.MatchString(line) {
		return ""
	}
	return strings.TrimSpace(line)
}

// probeExit makes a real request through the exit SOCKS and reads the
// exit country from Cloudflare's trace; "" country with nil error means
// traffic flowed but the country is unknown.
func probeExit(ctx context.Context, exitAddr string) (string, error) {
	dialer, err := socksproxy.SOCKS5("tcp", exitAddr, nil, &net.Dialer{Timeout: 10 * time.Second})
	if err != nil {
		return "", err
	}
	transport := &http.Transport{
		DialContext: func(ctx context.Context, network, addr string) (net.Conn, error) {
			return dialer.(socksproxy.ContextDialer).DialContext(ctx, network, addr)
		},
	}
	client := &http.Client{Transport: transport, Timeout: 15 * time.Second}
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, "https://www.cloudflare.com/cdn-cgi/trace", nil)
	if err != nil {
		return "", err
	}
	resp, err := client.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	body, err := io.ReadAll(io.LimitReader(resp.Body, 4096))
	if err != nil || resp.StatusCode != http.StatusOK {
		return "", errors.New("exit probe failed")
	}
	for _, line := range strings.Split(string(body), "\n") {
		if loc, ok := strings.CutPrefix(strings.TrimSpace(line), "loc="); ok && validCountry(loc) {
			return loc, nil
		}
	}
	return "", nil
}

type engineProcess struct{ cmd *exec.Cmd }

func (p *engineProcess) Kill() {
	if p.cmd.Process != nil {
		_ = p.cmd.Process.Kill()
	}
}
func (p *engineProcess) Wait() error { return p.cmd.Wait() }

func startEngineProcess(launch Launch, dir string, onLine func(string)) (runningProcess, error) {
	bin, ok := Binary()
	if !ok {
		return nil, errors.New("the WARP engine is not part of this build")
	}
	cmd := exec.Command(bin, launch.Args...)
	cmd.Dir = dir
	cmd.Env = engineEnv(launch.Env...)
	hideWindow(cmd)
	out, err := cmd.StdoutPipe()
	if err != nil {
		return nil, err
	}
	cmd.Stderr = cmd.Stdout
	if err := cmd.Start(); err != nil {
		return nil, err
	}
	go func() {
		scanner := bufio.NewScanner(out)
		scanner.Buffer(make([]byte, 64*1024), 1024*1024)
		for scanner.Scan() {
			onLine(engineMessage(stripANSI(scanner.Text())))
		}
	}()
	return &engineProcess{cmd: cmd}, nil
}
