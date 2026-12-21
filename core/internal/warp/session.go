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
	"sync/atomic"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
	socksproxy "golang.org/x/net/proxy"
)

// SessionStatus is the internal status a later UI renders. It never
// carries config values, paths, or server addresses. Readers get an
// atomically published snapshot (Status), so reading it never waits
// for a switch, probe, rollback, or process cleanup.
type SessionStatus struct {
	Phase             string `json:"phase"` // stopped|starting|probing|connected|rolling-back|error
	Route             string `json:"route,omitempty"`
	Protocol          string `json:"protocol,omitempty"`
	DesiredGeneration uint64 `json:"desired_generation"`
	AppliedGeneration uint64 `json:"applied_generation"`
	// OperationGeneration names the switch operation the busy/cancel
	// fields below belong to (0 before the first one).
	OperationGeneration uint64 `json:"operation_generation,omitempty"`
	// Busy: a switch operation is queued, probing, rolling back, or
	// cleaning up. Cancellable: CancelOperation can still stop it.
	Busy             bool     `json:"busy,omitempty"`
	Cancellable      bool     `json:"cancellable,omitempty"`
	CancelRequested  bool     `json:"cancel_requested,omitempty"`
	StartedAt        int64    `json:"started_at,omitempty"`  // operation start, unix ms
	UpdatedAt        int64    `json:"updated_at,omitempty"`  // last phase change, unix ms
	DeadlineAt       int64    `json:"deadline_at,omitempty"` // operation budget end, unix ms
	Identity         string   `json:"identity,omitempty"`
	RequestedRegion  string   `json:"requested_region,omitempty"`
	AvailableRegions []string `json:"available_regions,omitempty"`
	ActualRegion     string   `json:"actual_region,omitempty"`         // probed exit country, "" = unknown
	PsiphonSource    string   `json:"psiphon_config_source,omitempty"` // public-bootstrap|dedicated, never values
	Preset           string   `json:"preset,omitempty"`
	// Detail is a safe phase reason (queued|stopping-previous|
	// starting-engine|scanning|handshake|exit-loc|probing|
	// rolling-back|cancelling|connected), never engine log text,
	// config values, or addresses.
	Detail    string       `json:"detail,omitempty"`
	ErrorCode string       `json:"error_code,omitempty"`
	Actions   ActionStatus `json:"actions"`
	ExitAddr  string       `json:"-"` // loopback SOCKS of the final exit, core-internal
}

// Coordinated switch budgets. One probe phase gets ProbeTimeout; a
// whole switch (stop previous, candidate probe, candidate cleanup,
// rollback probe) gets SwitchBudget, which the operation publishes
// as its deadline so every waiter (core connect window, Dart) waits
// for the same bound instead of guessing a shorter one.
const (
	warpProbeTimeout    = 130 * time.Second
	probeAttemptTimeout = 10 * time.Second
	processKillWait     = 5 * time.Second
	switchMargin        = 15 * time.Second
)

// ProbeTimeout is one candidate/rollback probe phase's bound.
func ProbeTimeout(cfg AetherConfig) time.Duration {
	if cfg.UsesPsiphon() && cfg.Psiphon.ReadyTimeoutSeconds > 0 {
		return time.Duration(cfg.Psiphon.ReadyTimeoutSeconds) * time.Second
	}
	return warpProbeTimeout
}

// Candidate/rollback caps: a candidate gets the shorter of its
// probe bound and the candidate cap; a rollback (a config that
// already worked) gets a shorter cap still, so a bad country/
// protocol/exitLoc edit cannot hold the operation for the full
// ready timeout twice. WG with an empty endpoint scans, and an
// exitLoc filter can prolong the search — the caps bound both.
const (
	candidateCapPsiphon = 180 * time.Second
	candidateCapWarp    = 90 * time.Second
	candidateCapExit    = 150 * time.Second
	rollbackCapPsiphon  = 90 * time.Second
	rollbackCapWarp     = 60 * time.Second
)

// CandidateTimeout bounds one candidate probe phase.
func CandidateTimeout(cfg AetherConfig) time.Duration {
	cap := candidateCapWarp
	if cfg.Route == RouteWarp && cfg.Common.ExitLoc != "auto" {
		cap = candidateCapExit
	}
	if cfg.UsesPsiphon() {
		cap = candidateCapPsiphon
	}
	if t := ProbeTimeout(cfg); t < cap {
		return t
	}
	return cap
}

// RollbackTimeout bounds one rollback probe phase.
func RollbackTimeout(cfg AetherConfig) time.Duration {
	cap := rollbackCapWarp
	if cfg.UsesPsiphon() {
		cap = rollbackCapPsiphon
	}
	if t := ProbeTimeout(cfg); t < cap {
		return t
	}
	return cap
}

// SwitchBudget bounds a whole switch of cfg including a rollback to
// a previous config with the same bounds and every bounded process
// cleanup along the way.
func SwitchBudget(cfg AetherConfig) time.Duration {
	return CandidateTimeout(cfg) + RollbackTimeout(cfg) + 3*processKillWait + switchMargin
}

var errCancelled = &Error{Code: "cancelled", Msg: "the connection attempt was cancelled"}

// IsCancelled reports whether err is a cancelled switch operation.
func IsCancelled(err error) bool {
	var e *Error
	return errors.As(err, &e) && e.Code == "cancelled"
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

type processStarter func(launch Launch, dir string, onLine func(string), onExit func()) (runningProcess, error)

// switchOperation is one queued/running switch. done closes after
// its terminal status is published and its process cleanup finished
// (or hit its bound); err is then safe to read.
type switchOperation struct {
	gen    uint64
	cancel context.CancelFunc
	done   chan struct{}
	err    error
	// stale: Stop superseded this operation; it must not publish a
	// terminal phase over the stopped/newer state. Guarded by mu.
	stale bool
}

// SessionManager owns the Aether process for the aether engine mode:
// generation switch with probe and rollback, fail-closed while switching
// (ExitAddr is empty until the candidate really carries traffic).
//
// Locking: mu guards the fields below and is only ever held for
// short bookkeeping — never across process start/kill/wait, probing,
// rollback, file writes, or provider calls. Status readers use the
// atomically published snapshot and take no lock at all. opMu
// serializes switch / renew / scan execution (one identity, one
// engine); it is held by the operation goroutine, never by a status
// reader, and Stop/Cancel never wait for it unboundedly.
type SessionManager struct {
	mu           sync.Mutex
	opMu         sync.Mutex
	dir          string
	provider     AuthorizedProvider
	starter      processStarter
	probe        func(ctx context.Context, exitAddr string) (string, error)
	probeEvery   time.Duration
	probeTimeout time.Duration // test override; 0 = route default
	killWait     time.Duration // test override; 0 = processKillWait
	registerFn   func(ctx context.Context, dir string) error
	scanTimeout  time.Duration // test override; 0 = scanTimeoutCap
	scanSaveFn   func(cfg AetherConfig) error

	generation uint64
	applied    *AetherConfig
	desired    *AetherConfig
	proc       runningProcess
	status     SessionStatus
	entitled   bool
	cleanup    []string
	currentOp  *switchOperation

	snapshot atomic.Pointer[SessionStatus]

	actionMu     sync.Mutex
	actions      ActionStatus
	actionCancel context.CancelFunc
}

func NewSessionManager(dir string, provider AuthorizedProvider) *SessionManager {
	m := &SessionManager{
		dir: dir, provider: provider, starter: startEngineProcess,
		probe: probeExit, probeEvery: 500 * time.Millisecond, entitled: true,
		status:  SessionStatus{Phase: "stopped", Preset: DefaultPresetName},
		actions: defaultActionStatus(),
	}
	m.status.AvailableRegions = loadAvailableRegions(dir)
	m.status.UpdatedAt = time.Now().UnixMilli()
	m.publishLocked()
	m.registerFn = m.registerAllIdentities
	return m
}

// publishLocked stores a copy of m.status as the lock-free snapshot;
// mu is held. The regions slice is copied so a later update cannot
// mutate what a reader is looking at.
func (m *SessionManager) publishLocked() {
	status := m.status
	status.AvailableRegions = append([]string(nil), m.status.AvailableRegions...)
	m.snapshot.Store(&status)
}

// updateStatus mutates the status under mu (short bookkeeping only)
// and publishes the new snapshot.
func (m *SessionManager) updateStatus(fn func(*SessionStatus)) {
	m.mu.Lock()
	fn(&m.status)
	m.status.UpdatedAt = time.Now().UnixMilli()
	m.publishLocked()
	m.mu.Unlock()
}

func (m *SessionManager) killWaitBound() time.Duration {
	if m.killWait > 0 {
		return m.killWait
	}
	return processKillWait
}

// candidateBound/rollbackBound honor the test override.
func (m *SessionManager) candidateBound(cfg AetherConfig) time.Duration {
	if m.probeTimeout > 0 {
		return m.probeTimeout
	}
	return CandidateTimeout(cfg)
}

func (m *SessionManager) rollbackBound(cfg AetherConfig) time.Duration {
	if m.probeTimeout > 0 {
		return m.probeTimeout
	}
	return RollbackTimeout(cfg)
}

// setDetail publishes a safe phase reason for the current operation.
func (m *SessionManager) setDetail(op *switchOperation, detail string) {
	if snap := m.snapshot.Load(); snap != nil && snap.Detail == detail {
		return
	}
	m.updateStatus(func(s *SessionStatus) {
		if s.OperationGeneration == op.gen && s.Busy {
			s.Detail = detail
		}
	})
}

// classifyEngineLine maps an engine log line to a safe detail code
// or "". Only fixed codes leave here; the line itself (which can
// name endpoints/servers) never reaches the status.
func classifyEngineLine(line string) string {
	lower := strings.ToLower(line)
	switch {
	case strings.Contains(lower, "exit-loc") || strings.Contains(lower, "exit loc") || strings.Contains(lower, "colo"):
		return "exit-loc"
	case strings.Contains(lower, "handshake"):
		return "handshake"
	case strings.Contains(lower, "scan"):
		return "scanning"
	case strings.Contains(lower, "psiphon"):
		return "probing"
	default:
		return ""
	}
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

// Status is the atomically published snapshot plus the action
// state. It takes no session lock, so it answers at once even while
// a switch is probing or rolling back for minutes.
func (m *SessionManager) Status() SessionStatus {
	status := SessionStatus{Phase: "stopped", Preset: DefaultPresetName}
	if snap := m.snapshot.Load(); snap != nil {
		status = *snap
		status.AvailableRegions = append([]string(nil), snap.AvailableRegions...)
	}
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
	status := m.Status()
	return !status.Busy && status.Phase != "connected" &&
		status.Phase != "starting" && status.Phase != "probing" &&
		status.Phase != "rolling-back"
}

// ExitAddr is the final-exit SOCKS while connected, "" otherwise
// (fail-closed: callers must not fall back to direct). Lock-free:
// dialing never waits for a switch.
func (m *SessionManager) ExitAddr() string {
	snap := m.snapshot.Load()
	if snap == nil || snap.Phase != "connected" {
		return ""
	}
	return snap.ExitAddr
}

// SwitchAsync starts applying cfg in the background and returns at
// once with the operation generation: candidate first, probe,
// rollback to the previous working config on failure. Serial: two
// engines never share the state directory or identity. A switch
// queued behind a cancelled operation's bounded cleanup waits for
// that cleanup (its status already says starting/busy); a second
// live switch is refused as aether_busy. onDone, when set, runs in
// the operation goroutine after the terminal status is published.
func (m *SessionManager) SwitchAsync(ctx context.Context, cfg AetherConfig, onDone func(error)) (uint64, error) {
	cfg, err := cfg.Normalize()
	if err != nil {
		return 0, err
	}
	opCtx, cancel := context.WithCancel(ctx)
	m.mu.Lock()
	if !m.entitled {
		m.mu.Unlock()
		cancel()
		return 0, &Error{Code: "entitlement_closed", Msg: "this connection is not included in the current license"}
	}
	if m.currentOp != nil && !m.currentOp.stale {
		m.mu.Unlock()
		cancel()
		return 0, &Error{Code: "aether_busy", Msg: "another Aether operation is already running"}
	}
	m.generation++
	gen := m.generation
	prev := m.applied
	desired := cfg
	m.desired = &desired
	op := &switchOperation{gen: gen, cancel: cancel, done: make(chan struct{})}
	m.currentOp = op
	now := time.Now()
	budget := m.candidateBound(cfg) + switchMargin + 3*m.killWaitBound()
	if prev != nil {
		budget += m.rollbackBound(*prev)
	} else {
		budget += m.rollbackBound(cfg)
	}
	regions := m.status.AvailableRegions
	m.status = SessionStatus{
		Phase: "starting", Route: cfg.Route, Protocol: cfg.Protocol,
		DesiredGeneration: gen, OperationGeneration: gen,
		Busy: true, Cancellable: true, Detail: "queued",
		StartedAt: now.UnixMilli(), UpdatedAt: now.UnixMilli(),
		DeadlineAt:      now.Add(budget).UnixMilli(),
		RequestedRegion: cfg.PsiphonRegion, Identity: cfg.IdentityHash(),
		Preset: DefaultPresetName, AvailableRegions: regions,
	}
	m.publishLocked()
	m.mu.Unlock()
	logx.Info("aether operation gen=%d phase=starting route=%s protocol=%s started_at=%s deadline_at=%s",
		gen, cfg.Route, cfg.Protocol, now.Format(time.RFC3339), now.Add(budget).Format(time.RFC3339))
	go m.runSwitch(opCtx, op, cfg, prev, onDone)
	return gen, nil
}

// Switch is SwitchAsync waited for: cancelling ctx cancels the
// operation (no rollback after a cancel) and Switch returns once
// the bounded cleanup finished or its bound passed.
func (m *SessionManager) Switch(ctx context.Context, cfg AetherConfig) error {
	gen, err := m.SwitchAsync(ctx, cfg, nil)
	if err != nil {
		return err
	}
	op := m.operation(gen)
	if op == nil {
		return nil
	}
	select {
	case <-op.done:
		return op.err
	case <-ctx.Done():
		m.CancelOperation()
		select {
		case <-op.done:
			return op.err
		case <-time.After(m.killWaitBound() + probeAttemptTimeout + switchMargin):
			return errCancelled
		}
	}
}

func (m *SessionManager) operation(gen uint64) *switchOperation {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.currentOp != nil && m.currentOp.gen == gen {
		return m.currentOp
	}
	return nil
}

// WaitOperation waits for operation gen to finish and returns its
// error; an unknown/superseded generation returns nil at once.
func (m *SessionManager) WaitOperation(gen uint64) error {
	op := m.operation(gen)
	if op == nil {
		return nil
	}
	<-op.done
	return op.err
}

// CancelOperation cancels the running switch (candidate or
// rollback) promptly: the probe context ends, the candidate process
// is killed, and no rollback is attempted after a cancel. It never
// blocks on the operation. False when nothing is cancellable.
func (m *SessionManager) CancelOperation() bool {
	m.mu.Lock()
	op := m.currentOp
	if op == nil || op.stale {
		m.mu.Unlock()
		return false
	}
	if m.status.OperationGeneration == op.gen && m.status.Busy {
		m.status.CancelRequested = true
		m.status.Detail = "cancelling"
		m.status.UpdatedAt = time.Now().UnixMilli()
		m.publishLocked()
	}
	proc := m.proc
	m.mu.Unlock()
	logx.Info("aether operation gen=%d phase=cancel-requested at=%s", op.gen, time.Now().Format(time.RFC3339))
	op.cancel()
	if proc != nil {
		proc.Kill()
	}
	return true
}

// runSwitch is the operation goroutine. It holds opMu for execution
// (queued behind a superseded operation's cleanup or a scan/renew
// that is finishing) and mu only for short bookkeeping.
func (m *SessionManager) runSwitch(ctx context.Context, op *switchOperation, cfg AetherConfig, prev *AetherConfig, onDone func(error)) {
	started := time.Now()
	// Acquire execution serially, but a cancel while queued ends the
	// wait at once instead of after the previous cleanup.
	acquired := make(chan struct{})
	go func() {
		m.opMu.Lock()
		close(acquired)
	}()
	select {
	case <-acquired:
	case <-ctx.Done():
		// The acquisition goroutine still takes opMu when it frees;
		// hand it straight back so nothing is left locked.
		go func() {
			<-acquired
			m.opMu.Unlock()
		}()
		m.finishOperation(op, errCancelled, started, onDone)
		return
	}
	defer m.opMu.Unlock()
	err := m.executeSwitch(ctx, op, cfg, prev)
	m.finishOperation(op, err, started, onDone)
}

// finishOperation publishes the terminal busy/cancellable state,
// records the result, and wakes waiters. A stale (stopped)
// operation does not overwrite the stopped/newer phase.
func (m *SessionManager) finishOperation(op *switchOperation, err error, started time.Time, onDone func(error)) {
	op.err = err
	m.mu.Lock()
	if m.currentOp == op {
		m.currentOp = nil
	}
	if m.status.OperationGeneration == op.gen {
		m.status.Busy = false
		m.status.Cancellable = false
		// Terminal normalization: a cancel while queued (before the
		// operation ever ran) must not leave a busy phase behind.
		if IsCancelled(err) && m.status.Phase != "connected" {
			m.status.Phase = "stopped"
			m.status.ErrorCode = "cancelled"
			m.status.ExitAddr = ""
			m.status.ActualRegion = ""
			m.applied = nil
		} else if err != nil && m.status.Phase != "connected" &&
			m.status.Phase != "error" && m.status.Phase != "stopped" {
			m.status.Phase = "error"
			m.status.ErrorCode = errorCode(err)
			m.status.ExitAddr = ""
			m.status.ActualRegion = ""
		}
		m.status.UpdatedAt = time.Now().UnixMilli()
		m.publishLocked()
	}
	phase := m.status.Phase
	m.mu.Unlock()
	op.cancel()
	logx.Info("aether operation gen=%d phase=%s elapsed_ms=%d error_code=%s",
		op.gen, phase, time.Since(started).Milliseconds(), errorCode(err))
	if onDone != nil {
		onDone(err)
	}
	close(op.done)
}

func (m *SessionManager) executeSwitch(ctx context.Context, op *switchOperation, cfg AetherConfig, prev *AetherConfig) error {
	m.setDetail(op, "stopping-previous")
	// Stop the previous process first, outside every lock, bounded.
	m.stopCurrentProcess()
	if ctx.Err() != nil || m.isStale(op) {
		m.finishCancelled(op)
		return errCancelled
	}
	if err := m.startCandidate(ctx, op, cfg, m.candidateBound(cfg)); err != nil {
		if ctx.Err() != nil || m.isStale(op) || IsCancelled(err) {
			m.finishCancelled(op)
			return errCancelled
		}
		if prev != nil {
			m.updateStatus(func(s *SessionStatus) {
				if s.OperationGeneration != op.gen {
					return
				}
				s.Phase = "rolling-back"
				s.Route, s.Protocol = prev.Route, prev.Protocol
				s.RequestedRegion = prev.PsiphonRegion
				s.Identity = prev.IdentityHash()
				s.ErrorCode = errorCode(err)
				s.Detail = "rolling-back"
				s.ExitAddr = ""
				s.ActualRegion = ""
			})
			logx.Info("aether operation gen=%d phase=rolling-back at=%s error_code=%s",
				op.gen, time.Now().Format(time.RFC3339), errorCode(err))
			if rbErr := m.startCandidate(ctx, op, *prev, m.rollbackBound(*prev)); rbErr == nil {
				// Rolled back and carrying traffic on the previous
				// config; desired follows it so nothing later
				// reconnects onto the failed candidate. The
				// candidate's error stays visible in the status.
				m.mu.Lock()
				desired := *prev
				m.desired = &desired
				if m.status.OperationGeneration == op.gen {
					m.status.ErrorCode = errorCode(err)
					m.publishLocked()
				}
				m.mu.Unlock()
				return err
			} else if ctx.Err() != nil || m.isStale(op) || IsCancelled(rbErr) {
				m.finishCancelled(op)
				return errCancelled
			}
		}
		m.mu.Lock()
		m.applied = nil
		if prev != nil {
			desired := *prev
			m.desired = &desired
		}
		if m.status.OperationGeneration == op.gen && !op.stale {
			m.status.Phase = "error"
			m.status.ErrorCode = errorCode(err)
			m.status.ExitAddr = ""
			m.status.ActualRegion = ""
			m.publishLocked()
		}
		m.mu.Unlock()
		return err
	}
	return nil
}

// finishCancelled publishes the stopped terminal state for a
// cancelled operation that is still the current one.
func (m *SessionManager) finishCancelled(op *switchOperation) {
	m.mu.Lock()
	m.applied = nil
	if m.status.OperationGeneration == op.gen && !op.stale {
		m.status.Phase = "stopped"
		m.status.ErrorCode = "cancelled"
		m.status.ExitAddr = ""
		m.status.ActualRegion = ""
		m.publishLocked()
	}
	m.mu.Unlock()
}

func (m *SessionManager) isStale(op *switchOperation) bool {
	m.mu.Lock()
	defer m.mu.Unlock()
	return op.stale
}

// stopCurrentProcess takes the running process and its authorized
// files out of the manager, then kills/waits bounded and removes
// the files — all outside mu, so status and dialing never wait.
func (m *SessionManager) stopCurrentProcess() {
	m.mu.Lock()
	proc := m.proc
	m.proc = nil
	cleanup := m.cleanup
	m.cleanup = nil
	if m.status.Phase == "connected" {
		m.status.Phase = "stopped"
		m.status.ExitAddr = ""
		m.publishLocked()
	}
	m.mu.Unlock()
	killWaitBounded(proc, m.killWaitBound())
	for _, p := range cleanup {
		_ = os.Remove(p)
	}
}

// killWaitBounded kills proc (its whole tree for a real engine) and
// waits at most bound for it. A process that ignores the kill is
// left to a goroutine; the caller never waits unboundedly.
func killWaitBounded(proc runningProcess, bound time.Duration) {
	if proc == nil {
		return
	}
	proc.Kill()
	done := make(chan struct{})
	go func() {
		_ = proc.Wait()
		close(done)
	}()
	select {
	case <-done:
	case <-time.After(bound):
		logx.Warn("aether process cleanup timed out bound=%s", bound)
	}
}

// startCandidate launches cfg and probes it until it carries
// traffic or its phase bound passes. No manager lock is held across
// provider/file/process/probe work. Fail-closed: ExitAddr is only
// published after a successful probe, and only while this
// operation is still current and uncancelled.
func (m *SessionManager) startCandidateOnce(ctx context.Context, op *switchOperation, cfg AetherConfig, appliedCfg AetherConfig, bound time.Duration, handshake string, detail string) error {
	ports, err := pickPortBlock(2)
	if err != nil {
		return err
	}
	opts := LaunchOptions{BindAddr: ports[0], HelperPath: HelperPath(), StateDir: m.dir, HandshakeVia: handshake}
	if cfg.Route == RouteWarpPsiphon {
		// PattNG-style deterministic block: final Psiphon exit is
		// base, internal WARP listener is base+1.
		opts.PsiphonBind, opts.BindAddr = ports[0], ports[1]
	}
	var cleanup []string
	removeCleanup := func() {
		for _, p := range cleanup {
			_ = os.Remove(p)
		}
	}
	if cfg.UsesPsiphon() || handshake != "" {
		m.mu.Lock()
		provider := m.provider
		m.mu.Unlock()
		ac, err := resolveConfig(provider)
		if err != nil {
			return err
		}
		m.updateStatus(func(s *SessionStatus) {
			if s.OperationGeneration == op.gen {
				s.PsiphonSource = string(ac.Source)
			}
		})
		configPath, entriesPath, err := writeAuthorizedFiles(filepath.Join(m.dir, "authorized"), ac)
		if err != nil {
			return err
		}
		cleanup = append(cleanup, configPath)
		if entriesPath != "" {
			cleanup = append(cleanup, entriesPath)
		}
		opts.ConfigPath, opts.ServerEntries = configPath, entriesPath
		if cp := CapabilityPath(); cp != "" {
			if _, err := os.Stat(cp); err == nil {
				opts.CapabilityPath = cp
			}
		}
	}
	launch, err := BuildLaunch(cfg, opts)
	if err != nil {
		removeCleanup()
		return err
	}
	if err := os.MkdirAll(m.dir, 0o700); err != nil {
		removeCleanup()
		return err
	}
	_ = os.Chmod(m.dir, 0o700)
	if ctx.Err() != nil {
		removeCleanup()
		return errCancelled
	}
	if detail != "" {
		m.setDetail(op, detail)
	} else if m.Status().Phase != "rolling-back" {
		m.setDetail(op, "starting-engine")
	}
	// probeCtx ends with the operation context or the moment the
	// engine exits, so a dead candidate fails fast instead of
	// waiting out a probe attempt.
	probeCtx, probeCancel := context.WithCancel(ctx)
	defer probeCancel()
	var regions atomic.Pointer[[]string]
	var exited atomic.Bool
	var engineReason atomic.Pointer[string]
	var holder atomic.Pointer[runningProcess]
	proc, err := m.starter(launch, m.dir, func(line string) {
		if r := parseAvailableRegions(line); len(r) > 0 {
			regions.Store(&r)
		}
		if clean := SanitizeLogLine(line); clean != "" {
			lower := strings.ToLower(clean)
			if strings.Contains(lower, "address already in use") || strings.Contains(lower, "bind") && strings.Contains(lower, "in use") {
				reason := "bind_conflict"
				engineReason.Store(&reason)
			}
			if d := classifyEngineLine(clean); d != "" && detail == "" {
				m.setDetail(op, d)
			}
			if strings.Contains(lower, "error") {
				logx.Warn("AETHER: %s", clean)
			} else {
				logx.Debug("AETHER: %s", clean)
			}
		}
	}, func() {
		exited.Store(true)
		probeCancel()
		if p := holder.Load(); p != nil {
			m.processExited(*p)
		}
	})
	if err == nil {
		holder.Store(&proc)
		if exited.Load() {
			m.processExited(proc)
		}
	}
	if err != nil {
		removeCleanup()
		return &Error{Code: "engine_start_failed", Msg: "the connection engine could not start"}
	}
	// Register as the current process only while this operation is
	// still current; a stop that landed during the start kills it.
	m.mu.Lock()
	stale := op.stale || ctx.Err() != nil
	if !stale {
		m.proc = proc
		m.cleanup = append(m.cleanup, cleanup...)
		if m.status.OperationGeneration == op.gen && m.status.Phase != "rolling-back" {
			m.status.Phase = "probing"
			m.status.Detail = "probing"
			m.status.UpdatedAt = time.Now().UnixMilli()
			m.publishLocked()
		}
	}
	m.mu.Unlock()
	if stale {
		killWaitBounded(proc, m.killWaitBound())
		removeCleanup()
		return errCancelled
	}
	logx.Info("aether operation gen=%d phase=probing route=%s at=%s",
		op.gen, cfg.Route, time.Now().Format(time.RFC3339))
	deadline := time.Now().Add(bound)
	for {
		if exited.Load() {
			break
		}
		remaining := time.Until(deadline)
		if remaining <= 0 {
			break
		}
		attempt := probeAttemptTimeout
		if remaining < attempt {
			attempt = remaining
		}
		attemptCtx, cancel := context.WithTimeout(probeCtx, attempt)
		country, perr := m.probe(attemptCtx, launch.ExitAddr)
		cancel()
		if perr == nil && appliedCfg.Route == RouteWarp && appliedCfg.Common.ExitLoc != "auto" && country != appliedCfg.Common.ExitLoc {
			perr = &Error{Code: "exit_loc_unavailable", Msg: "the probed WARP exit country did not match the requested country"}
		}
		if perr == nil {
			m.mu.Lock()
			if op.stale || ctx.Err() != nil {
				m.mu.Unlock()
				m.clearProcess(proc)
				killWaitBounded(proc, m.killWaitBound())
				removeCleanup()
				return errCancelled
			}
			applied := appliedCfg
			m.applied = &applied
			if m.status.OperationGeneration == op.gen {
				m.status.Phase = "connected"
				m.status.Detail = "connected"
				m.status.Route, m.status.Protocol = appliedCfg.Route, appliedCfg.Protocol
				m.status.RequestedRegion = appliedCfg.PsiphonRegion
				m.status.Identity = appliedCfg.IdentityHash()
				m.status.AppliedGeneration = op.gen
				m.status.ExitAddr = launch.ExitAddr
				m.status.ActualRegion = country
				m.status.ErrorCode = ""
				if r := regions.Load(); r != nil && len(*r) > 0 {
					m.status.AvailableRegions = append([]string(nil), (*r)...)
				}
				m.status.UpdatedAt = time.Now().UnixMilli()
				m.publishLocked()
			}
			saved := append([]string(nil), m.status.AvailableRegions...)
			m.mu.Unlock()
			if r := regions.Load(); r != nil && len(*r) > 0 {
				saveAvailableRegions(m.dir, saved)
			}
			return nil
		}
		if ctx.Err() != nil || exited.Load() {
			break
		}
		select {
		case <-probeCtx.Done():
		case <-time.After(m.probeEvery):
		}
		if ctx.Err() != nil || exited.Load() {
			break
		}
	}
	m.clearProcess(proc)
	killWaitBounded(proc, m.killWaitBound())
	removeCleanup()
	if ctx.Err() != nil || m.isStale(op) {
		return errCancelled
	}
	if r := engineReason.Load(); r != nil && *r == "bind_conflict" {
		return &Error{Code: "bind_conflict", Msg: "a local connection port was already in use"}
	}
	if exited.Load() {
		return &Error{Code: "engine_exited", Msg: "the connection engine exited before carrying traffic"}
	}
	if appliedCfg.Route == RouteWarp && appliedCfg.Common.ExitLoc != "auto" {
		return &Error{Code: "exit_loc_unavailable", Msg: "the requested WARP exit country was not found on this network"}
	}
	return &Error{Code: "connection_probe_failed", Msg: "the connection did not carry traffic"}
}

// processExited records a connected engine process ending on its
// own: the session is no longer connected and no exit is offered.
// Exits during a switch/stop are ignored here (the operation owns
// that outcome; the process was already unregistered or probing).
func (m *SessionManager) processExited(proc runningProcess) {
	m.mu.Lock()
	if m.proc != proc || m.status.Phase != "connected" {
		m.mu.Unlock()
		return
	}
	m.proc = nil
	m.applied = nil
	cleanup := m.cleanup
	m.cleanup = nil
	m.status.Phase = "error"
	m.status.ErrorCode = "engine_exited"
	m.status.ExitAddr = ""
	m.status.ActualRegion = ""
	m.status.UpdatedAt = time.Now().UnixMilli()
	m.publishLocked()
	m.mu.Unlock()
	for _, p := range cleanup {
		_ = os.Remove(p)
	}
	logx.Warn("aether engine process exited while connected at=%s", time.Now().Format(time.RFC3339))
}

// clearProcess unregisters proc if it is still the current one and
// drops its authorized files from the cleanup list (the caller
// removes the files themselves).
func (m *SessionManager) clearProcess(proc runningProcess) {
	m.mu.Lock()
	if m.proc == proc {
		m.proc = nil
		m.cleanup = nil
	}
	m.mu.Unlock()
}

// Stop ends the session promptly and returns without waiting for
// cleanup: it cancels a running switch, scan, or renewal, kills
// the current process, removes authorized files, and publishes
// stopped at once. The bounded process/operation cleanup finishes
// in a goroutine and cannot resurrect the session (the operation
// is stale); a switch started right after queues behind it.
func (m *SessionManager) Stop() {
	m.CancelAction()
	m.mu.Lock()
	op := m.currentOp
	if op != nil {
		op.stale = true
	}
	m.generation++
	proc := m.proc
	m.proc = nil
	cleanup := m.cleanup
	m.cleanup = nil
	m.applied = nil
	regions := m.status.AvailableRegions
	busy := op != nil
	opGen := m.status.OperationGeneration
	startedAt, deadlineAt := m.status.StartedAt, m.status.DeadlineAt
	m.status = SessionStatus{
		Phase: "stopped", DesiredGeneration: m.generation,
		OperationGeneration: opGen, Busy: busy,
		CancelRequested: busy, StartedAt: startedAt, DeadlineAt: deadlineAt,
		UpdatedAt: time.Now().UnixMilli(),
		Preset:    DefaultPresetName, AvailableRegions: regions,
	}
	m.publishLocked()
	m.mu.Unlock()
	if op != nil {
		op.cancel()
	}
	if proc != nil {
		proc.Kill()
	}
	for _, p := range cleanup {
		_ = os.Remove(p)
	}
	if proc != nil || op != nil {
		bound := m.killWaitBound()
		go func() {
			killWaitBounded(proc, bound)
			if op != nil {
				select {
				case <-op.done:
				case <-time.After(bound + probeAttemptTimeout):
					logx.Warn("aether operation gen=%d cleanup still running after stop bound", op.gen)
				}
			}
		}()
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

// engineProcess is one engine child. A single goroutine owns
// cmd.Wait (concurrent Wait calls are not supported); Wait reads
// its cached result, and onExit fires the moment the process ends
// so a candidate that dies early fails fast instead of probing a
// dead exit until its cap.
type engineProcess struct {
	cmd  *exec.Cmd
	done chan struct{}
	err  error
}

// Kill ends the whole engine tree (engine + Psiphon helper).
func (p *engineProcess) Kill() { killProcessTree(p.cmd) }
func (p *engineProcess) Wait() error {
	<-p.done
	return p.err
}

func startEngineProcess(launch Launch, dir string, onLine func(string), onExit func()) (runningProcess, error) {
	bin, ok := Binary()
	if !ok {
		return nil, errors.New("the WARP engine is not part of this build")
	}
	cmd := exec.Command(bin, launch.Args...)
	cmd.Dir = dir
	cmd.Env = engineEnv(launch.Env...)
	// Bounded Wait: a helper holding the output pipe cannot keep
	// Wait (and with it cleanup) hanging after the engine is killed.
	cmd.WaitDelay = processKillWait
	hideWindow(cmd)
	prepareProcess(cmd)
	out, err := cmd.StdoutPipe()
	if err != nil {
		return nil, err
	}
	cmd.Stderr = cmd.Stdout
	if err := cmd.Start(); err != nil {
		return nil, err
	}
	proc := &engineProcess{cmd: cmd, done: make(chan struct{})}
	go func() {
		scanner := bufio.NewScanner(out)
		scanner.Buffer(make([]byte, 64*1024), 1024*1024)
		for scanner.Scan() {
			onLine(engineMessage(stripANSI(scanner.Text())))
		}
	}()
	go func() {
		proc.err = cmd.Wait()
		close(proc.done)
		if onExit != nil {
			onExit()
		}
	}()
	return proc, nil
}
