package warp

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"sync/atomic"
	"testing"
	"time"
)

// freezeProc is a fake engine process; Wait can block forever to
// prove cleanup is bounded.
type freezeProc struct {
	killed   atomic.Bool
	waitGate chan struct{} // nil: Wait returns at once
}

func (p *freezeProc) Kill() { p.killed.Store(true) }
func (p *freezeProc) Wait() error {
	if p.waitGate != nil {
		<-p.waitGate
	}
	return nil
}

func freezeManager(t *testing.T) *SessionManager {
	t.Helper()
	helper := filepath.Join(t.TempDir(), "psiphon-helper")
	if err := os.WriteFile(helper, []byte("x"), 0o600); err != nil {
		t.Fatal(err)
	}
	SetHelperBinary(helper)
	t.Cleanup(func() { SetHelperBinary("") })
	m := NewSessionManager(t.TempDir(), nil)
	m.probeTimeout = 5 * time.Second
	m.killWait = 100 * time.Millisecond
	m.probe = func(context.Context, string) (string, error) {
		if c := m.DesiredConfig().Common.ExitLoc; c != "" && c != "auto" {
			return c, nil
		}
		return "NL", nil
	}
	return m
}

func freezeCfg(route, protocol string) AetherConfig {
	cfg := DefaultAetherConfig()
	cfg.Route = route
	cfg.Protocol = protocol
	cfg.PsiphonRegion = "DE"
	cfg.Common.ExitLoc = "NL"
	cfg.Psiphon.ReadyTimeoutSeconds = 600
	return cfg
}

// Every route x protocol (MASQUE and WG at least) switches through
// the same async, nonblocking operation, including a Psiphon region
// and a WARP exitLoc country change.
func TestSwitchMatrixRoutesProtocols(t *testing.T) {
	for _, route := range []string{RouteWarp, RoutePsiphon, RouteWarpPsiphon} {
		for _, protocol := range []string{ProtocolMASQUE, ProtocolWG} {
			t.Run(route+"/"+protocol, func(t *testing.T) {
				m := freezeManager(t)
				starts := 0
				m.starter = func(Launch, string, func(string), func()) (runningProcess, error) {
					starts++
					return &freezeProc{}, nil
				}
				// Connect, then change country (region + exitLoc).
				if err := m.Switch(context.Background(), freezeCfg(route, protocol)); err != nil {
					t.Fatal(err)
				}
				next := freezeCfg(route, protocol)
				next.PsiphonRegion = "FR"
				next.Common.ExitLoc = "DE"
				gen, err := m.SwitchAsync(context.Background(), next, nil)
				if err != nil {
					t.Fatal(err)
				}
				if err := m.WaitOperation(gen); err != nil {
					t.Fatal(err)
				}
				st := m.Status()
				if st.Phase != "connected" || st.Busy || st.Detail != "connected" {
					t.Fatalf("status = %+v", st)
				}
				if st.Route != route || st.Protocol != protocol {
					t.Fatalf("route/protocol = %s/%s", st.Route, st.Protocol)
				}
				if m.ExitAddr() == "" {
					t.Fatal("connected session has no exit (fail-closed broken)")
				}
				if starts != 2 {
					t.Fatalf("starts = %d, want 2", starts)
				}
			})
		}
	}
}

// Status reads never wait for a probing switch (the freeze), for
// WG + WARP-only exitLoc as much as for MASQUE + Psiphon.
func TestStatusDoesNotBlockDuringProbe(t *testing.T) {
	for _, tc := range []struct{ route, protocol string }{
		{RouteWarp, ProtocolWG},
		{RouteWarpPsiphon, ProtocolWG},
		{RoutePsiphon, ProtocolMASQUE},
	} {
		m := freezeManager(t)
		m.probeTimeout = 30 * time.Second
		entered := make(chan struct{}, 1)
		m.probe = func(ctx context.Context, _ string) (string, error) {
			select {
			case entered <- struct{}{}:
			default:
			}
			<-ctx.Done()
			return "", ctx.Err()
		}
		m.starter = func(_ Launch, _ string, onLine func(string), _ func()) (runningProcess, error) {
			onLine("scanning endpoints for exit-loc")
			return &freezeProc{}, nil
		}
		gen, err := m.SwitchAsync(context.Background(), freezeCfg(tc.route, tc.protocol), nil)
		if err != nil {
			t.Fatal(err)
		}
		<-entered
		start := time.Now()
		st := m.Status()
		_ = m.ExitAddr()
		_ = m.OperationBusy()
		if took := time.Since(start); took > 200*time.Millisecond {
			t.Fatalf("%s/%s status took %s during probe", tc.route, tc.protocol, took)
		}
		if !st.Busy || !st.Cancellable || st.OperationGeneration != gen {
			t.Fatalf("busy status = %+v", st)
		}
		if st.Detail == "" || st.DeadlineAt <= st.StartedAt {
			t.Fatalf("detail/deadline = %q %d..%d", st.Detail, st.StartedAt, st.DeadlineAt)
		}
		if m.ExitAddr() != "" {
			t.Fatal("exit exposed before probe success (fail-closed broken)")
		}
		// Cancel is prompt and runs no rollback.
		m.CancelOperation()
		if err := m.WaitOperation(gen); !IsCancelled(err) {
			t.Fatalf("cancel err = %v", err)
		}
		if st := m.Status(); st.Phase != "stopped" || st.Busy || st.ErrorCode != "cancelled" {
			t.Fatalf("after cancel = %+v", st)
		}
	}
}

// Cancelling during rollback ends the operation promptly.
func TestCancelDuringRollback(t *testing.T) {
	m := freezeManager(t)
	m.probeTimeout = 300 * time.Millisecond
	m.probeEvery = 10 * time.Millisecond
	calls := 0
	rollbackEntered := make(chan struct{}, 1)
	m.probe = func(ctx context.Context, _ string) (string, error) {
		calls++
		switch calls {
		case 1:
			return "NL", nil // initial connect
		case 2:
			// The rollback phase (same goroutine) gets a long
			// bound so the test can cancel inside it.
			m.probeTimeout = 30 * time.Second
			return "", errors.New("dead candidate")
		default:
			if m.Status().Phase != "rolling-back" {
				return "", errors.New("dead candidate")
			}
			select {
			case rollbackEntered <- struct{}{}:
			default:
			}
			<-ctx.Done()
			return "", ctx.Err()
		}
	}
	m.starter = func(Launch, string, func(string), func()) (runningProcess, error) {
		return &freezeProc{}, nil
	}
	cfg := freezeCfg(RouteWarp, ProtocolWG)
	if err := m.Switch(context.Background(), cfg); err != nil {
		t.Fatal(err)
	}
	next := cfg
	next.Common.ExitLoc = "DE"
	gen, err := m.SwitchAsync(context.Background(), next, nil)
	if err != nil {
		t.Fatal(err)
	}
	<-rollbackEntered
	if st := m.Status(); st.Phase != "rolling-back" || st.Detail != "rolling-back" {
		t.Fatalf("rollback status = %+v", st)
	}
	start := time.Now()
	m.CancelOperation()
	if err := m.WaitOperation(gen); !IsCancelled(err) {
		t.Fatalf("cancel err = %v", err)
	}
	if took := time.Since(start); took > 2*time.Second {
		t.Fatalf("rollback cancel took %s", took)
	}
	if st := m.Status(); st.Phase != "stopped" || m.ExitAddr() != "" {
		t.Fatalf("after rollback cancel = %+v exit %q", st, m.ExitAddr())
	}
}

// Stop (disconnect / entitlement loss / app close) during a probe
// returns at once and the stale operation cannot resurrect it.
func TestStopDuringProbeDoesNotResurrect(t *testing.T) {
	m := freezeManager(t)
	m.probeTimeout = 30 * time.Second
	entered := make(chan struct{}, 1)
	m.probe = func(ctx context.Context, _ string) (string, error) {
		select {
		case entered <- struct{}{}:
		default:
		}
		<-ctx.Done()
		return "", ctx.Err()
	}
	m.starter = func(Launch, string, func(string), func()) (runningProcess, error) {
		return &freezeProc{}, nil
	}
	gen, err := m.SwitchAsync(context.Background(), freezeCfg(RouteWarpPsiphon, ProtocolWG), nil)
	if err != nil {
		t.Fatal(err)
	}
	<-entered
	start := time.Now()
	m.Stop()
	if took := time.Since(start); took > time.Second {
		t.Fatalf("Stop took %s", took)
	}
	_ = m.WaitOperation(gen)
	time.Sleep(50 * time.Millisecond)
	if st := m.Status(); st.Phase != "stopped" || st.Busy || m.ExitAddr() != "" {
		t.Fatalf("after stop = %+v exit %q", st, m.ExitAddr())
	}
}

// A process whose Wait never returns cannot hold cleanup (or Stop).
func TestBoundedCleanupWhenWaitHangs(t *testing.T) {
	m := freezeManager(t)
	proc := &freezeProc{waitGate: make(chan struct{})}
	defer close(proc.waitGate)
	m.starter = func(Launch, string, func(string), func()) (runningProcess, error) {
		return proc, nil
	}
	if err := m.Switch(context.Background(), freezeCfg(RouteWarp, ProtocolMASQUE)); err != nil {
		t.Fatal(err)
	}
	start := time.Now()
	m.Stop()
	if took := time.Since(start); took > time.Second {
		t.Fatalf("Stop with hung Wait took %s", took)
	}
	if !proc.killed.Load() {
		t.Fatal("process tree was not killed")
	}
}

// An engine that exits early fails the candidate fast, long before
// its probe cap.
func TestEngineEarlyExitFailsFast(t *testing.T) {
	m := freezeManager(t)
	m.probeTimeout = 30 * time.Second
	m.probe = func(ctx context.Context, _ string) (string, error) {
		<-ctx.Done()
		return "", ctx.Err()
	}
	m.starter = func(_ Launch, _ string, _ func(string), onExit func()) (runningProcess, error) {
		go func() {
			time.Sleep(50 * time.Millisecond)
			onExit()
		}()
		return &freezeProc{}, nil
	}
	start := time.Now()
	err := m.Switch(context.Background(), freezeCfg(RouteWarp, ProtocolWG))
	if err == nil {
		t.Fatal("dead engine switch succeeded")
	}
	if took := time.Since(start); took > 3*time.Second {
		t.Fatalf("early exit took %s to fail", took)
	}
}

// Candidate/rollback caps are separate and shorter than a long
// ready timeout; the published budget covers both plus cleanup.
func TestCandidateRollbackCaps(t *testing.T) {
	warpWG := freezeCfg(RouteWarp, ProtocolWG)
	if got := CandidateTimeout(warpWG); got != 130*time.Second { // manual exitLoc ladder
		t.Fatalf("manual warp candidate cap = %s", got)
	}
	warpWG.Common.ExitLoc = "auto"
	if got := CandidateTimeout(warpWG); got != 90*time.Second {
		t.Fatalf("warp candidate cap = %s", got)
	}
	if got := RollbackTimeout(warpWG); got != 60*time.Second {
		t.Fatalf("warp rollback cap = %s", got)
	}
	psiphon := freezeCfg(RouteWarpPsiphon, ProtocolWG) // ready 600s
	if got := CandidateTimeout(psiphon); got != 180*time.Second {
		t.Fatalf("psiphon candidate cap = %s", got)
	}
	if got := RollbackTimeout(psiphon); got != 90*time.Second {
		t.Fatalf("psiphon rollback cap = %s", got)
	}
	if got, want := SwitchBudget(psiphon), 180*time.Second+90*time.Second+3*processKillWait+switchMargin; got != want {
		t.Fatalf("budget = %s, want %s", got, want)
	}
	short := freezeCfg(RoutePsiphon, ProtocolMASQUE)
	short.Psiphon.ReadyTimeoutSeconds = 45
	if got := CandidateTimeout(short); got != 45*time.Second {
		t.Fatalf("short ready candidate = %s", got)
	}
}

// A second switch while one probes is refused as busy, not queued
// behind minutes of probing (except behind bounded cleanup).
func TestSecondSwitchBusy(t *testing.T) {
	m := freezeManager(t)
	m.probeTimeout = 30 * time.Second
	entered := make(chan struct{}, 1)
	m.probe = func(ctx context.Context, _ string) (string, error) {
		select {
		case entered <- struct{}{}:
		default:
		}
		<-ctx.Done()
		return "", ctx.Err()
	}
	m.starter = func(Launch, string, func(string), func()) (runningProcess, error) {
		return &freezeProc{}, nil
	}
	gen, err := m.SwitchAsync(context.Background(), freezeCfg(RouteWarp, ProtocolWG), nil)
	if err != nil {
		t.Fatal(err)
	}
	<-entered
	if _, err := m.SwitchAsync(context.Background(), freezeCfg(RouteWarp, ProtocolMASQUE), nil); err == nil {
		t.Fatal("second switch accepted while probing")
	} else {
		var e *Error
		if !errors.As(err, &e) || e.Code != "aether_busy" {
			t.Fatalf("second switch err = %v", err)
		}
	}
	m.CancelOperation()
	_ = m.WaitOperation(gen)
}
