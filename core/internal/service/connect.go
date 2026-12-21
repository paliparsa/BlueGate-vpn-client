package service

import (
	"context"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/netstate"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/proxy"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/warp"
)

// An explicit connect owns its first wake and one retry within connectWindow.
// A wake can already try more than one endpoint or transport. With WARP
// allowed it has connectWindowWarp: the direct try (about 25 s), a WARP
// search on a new network (up to warpReadyWait), and the connection
// through WARP. Through WARP alone, or always through it, there is no
// direct way to fall back on, and it has connectWindowWarpOnly. A wake WARP
// failed (searching, or its tunnel lost) does not count against the retry:
// WARP keeps at it within the window.
var (
	connectWindow         = time.Minute
	connectWindowWarp     = 3 * time.Minute
	connectWindowWarpOnly = 10 * time.Minute
)

const (
	connectWakeLimit  = 2
	connectPoll       = 200 * time.Millisecond
	connectRetryDelay = 2 * time.Second
)

type connectAttempt struct {
	ctx      context.Context
	cancel   context.CancelFunc
	failures int // guarded by Daemon.mu
}

// Connect turns the proxy on for the user of an app, and gives the connect
// up after connectWindow (connectWindowWarp with WARP allowed) unless it
// reaches Mozilla.
func (d *Daemon) Connect() {
	if d.entitlementGate.Load() && !d.entitlementOpen("connectCurrent") {
		logx.Warn("proxy connect refused: no valid entitlement")
		return
	}
	window := connectWindow
	cfg := d.config()
	switch n := cfg.Network; {
	case cfg.Engine.Mode == config.EngineAether:
		// The same budget the switch operation publishes as its
		// deadline (candidate + rollback + bounded cleanup), so
		// the connect is never given up while the probe it asked
		// for is still legitimately running.
		window = warp.SwitchBudget(cfg.Aether) + 30*time.Second
	case warpOnly(n), warpAlways(n):
		window = connectWindowWarpOnly
	case warpWanted(n):
		window = connectWindowWarp
	}
	ctx, cancel := context.WithTimeout(context.Background(), window)
	attempt := &connectAttempt{ctx: ctx, cancel: cancel}
	d.mu.Lock()
	d.endConnectLocked()
	d.autoConnect = nil
	d.connectAttempt, d.connectFailure = attempt, ""
	d.lastTest = nil
	wasOff := d.off
	d.off = false
	if wasOff {
		d.engineGeneration++
		d.engineIdentity = engineIdentity(d.cfg.Engine)
	}
	d.mu.Unlock()
	if wasOff {
		logx.Info("proxy turned on=true")
		d.RequestRestart()
	}
	go d.retryConnect(attempt)
	go d.watchConnect(attempt)
}

// markConnected completes an explicit connect only for the current engine.
func (d *Daemon) markConnected(engine *proxyEngine, attempt *connectAttempt) {
	d.mu.Lock()
	if d.connectAttempt == attempt && d.engine == engine && !d.off {
		d.endConnectLocked()
	}
	d.mu.Unlock()
}

// ConnectPending reports that the explicit connection can still
// retry, or an Aether switch is still probing/rolling back. It
// takes d.mu only briefly and reads the lock-free session snapshot,
// so it never waits for a probe.
func (d *Daemon) ConnectPending() bool {
	d.mu.Lock()
	pending := d.connectAttempt != nil
	off := d.off
	d.mu.Unlock()
	if pending {
		return true
	}
	return !off && d.AetherStatus().Busy
}

// endConnect ends a connect attempt: the user acted.
func (d *Daemon) endConnect() {
	d.mu.Lock()
	d.endConnectLocked()
	d.mu.Unlock()
}

func (d *Daemon) endConnectLocked() {
	if d.connectAttempt != nil {
		d.connectAttempt.cancel()
		d.connectAttempt = nil
	}
}

// retryConnect drives the same wake path as client traffic. It respects
// wakeRetryAt and shares the wake lock with any incoming client or test.
func (d *Daemon) retryConnect(attempt *connectAttempt) {
	ticker := time.NewTicker(connectPoll)
	defer ticker.Stop()
	for attempt.ctx.Err() == nil {
		if engine := d.currentEngine(); engine != nil {
			if engine.transport == "aether" {
				// The session probe decides; the engine watcher
				// completes/fails the attempt. Never wake Mozilla.
				if d.AetherStatus().Phase == "connected" && d.engineApplied(engine) {
					d.markConnected(engine, attempt)
					return
				}
			} else if engine.xray != nil {
				// Xray starts with the engine; there is no wake.
				// Only the desired config counts: a still-running
				// previous profile must not complete this connect.
				if engine.xray.Running() && d.engineApplied(engine) {
					d.markConnected(engine, attempt)
					return
				}
			} else if _, release, err := d.useController(engine, wakeForClient); err == nil {
				release()
				d.markConnected(engine, attempt)
				return
			}
		}
		select {
		case <-d.stop:
			return
		case <-attempt.ctx.Done():
			return
		case <-ticker.C:
		}
	}
}

func (d *Daemon) watchConnect(attempt *connectAttempt) {
	select {
	case <-d.stop:
		attempt.cancel()
		return
	case <-attempt.ctx.Done():
	}
	if attempt.ctx.Err() != context.DeadlineExceeded {
		return
	}
	// A still-running call has no confirmed cause. Use a neutral final
	// message unless the supervisor knows what prevented it from starting.
	d.mu.Lock()
	reason := proxy.FailureOther
	switch d.state.Code {
	case CodeWaitingForNetwork:
		reason = proxy.FailureNoNetwork
	case CodeNoAccounts, CodeNoUsableAccount:
		reason = proxy.FailureNoAccount
	}
	d.mu.Unlock()
	if netstate.ReportedDown() {
		reason = proxy.FailureNoNetwork
	}
	d.failConnect(attempt, reason)
}

// noteConnectFailure counts actual wakes, not requests rejected during
// backoff. A quota or account error that cannot improve soon ends the wait.
func (d *Daemon) noteConnectFailure(engine *proxyEngine, attempt *connectAttempt, code string, lasting bool) {
	if attempt == nil {
		return
	}
	d.mu.Lock()
	if d.connectAttempt != attempt || d.engine != engine || d.off || attempt.ctx.Err() != nil {
		d.mu.Unlock()
		return
	}
	if code != proxy.FailureWarp {
		attempt.failures++
	}
	done := lasting || attempt.failures >= connectWakeLimit
	d.mu.Unlock()
	if done {
		d.failConnect(attempt, code)
	}
}

func (d *Daemon) failConnect(attempt *connectAttempt, reason string) {
	d.mu.Lock()
	if d.connectAttempt != attempt || d.off {
		d.mu.Unlock()
		return
	}
	d.endConnectLocked()
	d.connectFailure, d.off = reason, true
	d.mu.Unlock()
	logx.Warn("connection attempts ended; the proxy is off again reason=%s", reason)
	d.RequestRestart()
}

// RetryNow drops the waits that failures left before the next attempt, for
// a user who is looking (the app came to the front): the next connection
// tries at once. Failures that retrying cannot fix (a spent quota, an
// account that must sign in again) keep theirs.
func (d *Daemon) RetryNow() {
	engine := d.currentEngine()
	if engine == nil {
		return
	}
	engine.retryNow()
	if controller := engine.currentController(); controller != nil {
		controller.RetryNow()
	}
}
