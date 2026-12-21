package service

import (
	"net"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/accounts"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/proxy"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/warp"
)

// sleepEngine installs a fake engine binary that just sleeps, so a
// switch stays in its probe phase until cancelled (WG/WARP-only
// country change included).
func sleepEngine(t *testing.T) {
	t.Helper()
	bin := filepath.Join(t.TempDir(), "aether-sleep")
	if err := os.WriteFile(bin, []byte("#!/bin/sh\nsleep 60\n"), 0o755); err != nil {
		t.Fatal(err)
	}
	warp.SetBinary(bin)
	t.Cleanup(func() { warp.SetBinary("") })
}

func freezeDaemon(t *testing.T, off bool) *Daemon {
	t.Helper()
	dir := t.TempDir()
	paths, err := ResolveDataPaths(dir)
	if err != nil {
		t.Fatal(err)
	}
	d := &Daemon{
		paths: paths, notices: &proxy.Notices{}, conns: &proxy.Connections{},
		usage:   newUsageRecorder(paths.Usage),
		routing: routingState{wake: make(chan struct{}, 1)},
		restart: make(chan struct{}, 1), stop: make(chan struct{}),
	}
	d.cfg = config.Default()
	store, order, err := OpenAccounts(paths, &d.cfg)
	if err != nil {
		t.Fatal(err)
	}
	d.store = store
	mgr, err := accounts.NewManager(store, order, accounts.Policy{}, paths.State)
	if err != nil {
		t.Fatal(err)
	}
	d.mgr = mgr
	d.pool = proxy.NewAccountPool(store, mgr)
	d.failover = proxy.NewServerFailover(paths.Selection)
	d.signins = newSignInRegistry(d)
	d.cfg.Engine.Mode = config.EngineAether
	d.cfg.Aether = warp.DefaultAetherConfig()
	d.cfg.Aether.Route = warp.RouteWarp
	d.cfg.Aether.Protocol = warp.ProtocolWG
	d.off = off
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { listener.Close() })
	d.engine = &proxyEngine{transport: "aether", cfg: d.cfg, listener: listener}
	return d
}

func waitAether(t *testing.T, d *Daemon, what string, ok func(warp.SessionStatus) bool) warp.SessionStatus {
	t.Helper()
	deadline := time.Now().Add(10 * time.Second)
	for time.Now().Before(deadline) {
		if st := d.AetherStatus(); ok(st) {
			return st
		}
		time.Sleep(20 * time.Millisecond)
	}
	t.Fatalf("timed out waiting for %s; status %+v", what, d.AetherStatus())
	return warp.SessionStatus{}
}

// While a WG/WARP-only settings switch probes, every status read the
// UI/Android watcher makes answers at once, and cancel/disconnect
// stop the operation promptly.
func TestDaemonStatusDoesNotBlockDuringAetherProbe(t *testing.T) {
	sleepEngine(t)
	d := freezeDaemon(t, false)
	next := d.cfg.Aether
	next.Common.ExitLoc = "NL" // old manual value, normalized to auto
	next.Common.Scan = warp.ScanThorough
	start := time.Now()
	st, err := d.SetAetherSettings(next)
	if err != nil {
		t.Fatal(err)
	}
	if took := time.Since(start); took > time.Second {
		t.Fatalf("connected country save took %s (must return busy at once)", took)
	}
	if !st.Busy || !st.Cancellable || st.OperationGeneration == 0 || st.DeadlineAt == 0 {
		t.Fatalf("save status = %+v", st)
	}
	waitAether(t, d, "probing", func(s warp.SessionStatus) bool {
		return s.Busy && (s.Phase == "probing" || s.Phase == "starting")
	})
	start = time.Now()
	_, _ = d.StatusView()
	_ = d.ExitCountry()
	_ = d.ConnectPending()
	_ = d.IsOn()
	_ = d.AetherStatus()
	if took := time.Since(start); took > 500*time.Millisecond {
		t.Fatalf("status reads took %s during probe", took)
	}
	if got := d.ExitCountry(); got != "" {
		t.Fatalf("exit country %q before probe success", got)
	}
	if !d.ConnectPending() {
		t.Fatal("ConnectPending false during probing switch")
	}
	// Cancel: prompt, no rollback, saved settings kept.
	start = time.Now()
	_ = d.CancelAetherOperation()
	st = waitAether(t, d, "cancelled", func(s warp.SessionStatus) bool { return !s.Busy })
	if took := time.Since(start); took > 3*time.Second {
		t.Fatalf("cancel took %s", took)
	}
	if st.ErrorCode != "cancelled" || st.Phase != "stopped" {
		t.Fatalf("after cancel = %+v", st)
	}
	if got := d.config().Aether.Common.ExitLoc; got != "auto" {
		t.Fatalf("cancelled save lost settings: exitLoc %q", got)
	}
}

// Disconnect (setOn false) cancels a probing switch at once.
func TestDisconnectCancelsAetherProbe(t *testing.T) {
	sleepEngine(t)
	d := freezeDaemon(t, false)
	next := d.cfg.Aether
	next.Protocol = warp.ProtocolMASQUE
	next.Common.ExitLoc = "DE"
	if _, err := d.SetAetherSettings(next); err != nil {
		t.Fatal(err)
	}
	waitAether(t, d, "busy", func(s warp.SessionStatus) bool { return s.Busy })
	start := time.Now()
	d.setOn(false)
	if took := time.Since(start); took > time.Second {
		t.Fatalf("setOn(false) took %s during probe", took)
	}
	st := waitAether(t, d, "stopped", func(s warp.SessionStatus) bool { return !s.Busy })
	if st.Phase != "stopped" {
		t.Fatalf("after disconnect = %+v", st)
	}
}

// A disconnected country/protocol save is stored at once and starts
// no operation, for WG and MASQUE alike.
func TestDisconnectedCountrySaveStartsNoOperation(t *testing.T) {
	for _, protocol := range []string{warp.ProtocolWG, warp.ProtocolMASQUE} {
		d := freezeDaemon(t, true)
		next := d.cfg.Aether
		next.Protocol = protocol
		next.Common.ExitLoc = "FR"
		next.PsiphonRegion = "DE"
		start := time.Now()
		st, err := d.SetAetherSettings(next)
		if err != nil {
			t.Fatal(err)
		}
		if took := time.Since(start); took > time.Second {
			t.Fatalf("%s disconnected save took %s", protocol, took)
		}
		if st.Busy {
			t.Fatalf("%s disconnected save started an operation: %+v", protocol, st)
		}
		if got := d.config().Aether; got.Common.ExitLoc != "auto" || got.Protocol != protocol {
			t.Fatalf("%s stored = %+v", protocol, got)
		}
	}
}
