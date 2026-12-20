package desktop

import (
	"context"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"slices"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/egress"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/proxy"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/service"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/version"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/warp"
)

// The TUN mode in the app's core process. While the daemon wants a TUN
// (Daemon.TunWanted), tunSync holds a session with the TUN service
// (cmd/bluegate-vpn-tun, protocol internal/tunapi): it opens the adapter,
// binds the core's own connections outside it (egress), routes everything
// into it, and closes it when the mode changes, the proxy goes off, or the
// app quits. However this process ends, its pipe connection ends with it,
// and the service then takes the TUN down by itself.

// tunHost is the part of the daemon tunSync uses; tests fake it.
type tunHost interface {
	TunWanted() bool
	EngineGeneration() uint64
	OpenTunListener() (addr, user, password string, err error)
	CloseTunListener()
	SetTunStatus(service.TunStatus)
	ReconnectUpstream()
	TunPrograms() []config.TunProgram
	TunMTU() int
	TunUDPPorts() []proxy.PortRange
	NoteRefusedUDP(program, path string)
}

// Replaced in tests.
var (
	tunDial      = tunapi.Dial
	tunInstalled = tunapi.Installed
	setTun       = egress.SetTun
	clearTun     = egress.ClearTun
	tunPoll      = time.Second
	// tunRestartWait bounds the wait for the service to answer again after
	// it updated itself.
	tunRestartWait = 30 * time.Second
)

// tunReplyTimeout bounds a reply of the service; creating the adapter can
// take a few seconds.
const tunReplyTimeout = 30 * time.Second

type tunSync struct {
	host tunHost
	// bundled is the service executable beside the core, which an older
	// service is updated from.
	bundled string
	conn    *tunapi.Conn
	// events are the service's messages while the TUN runs; closed when
	// the connection ends.
	events   chan tunapi.Message
	retryAt  time.Time
	failures int
	// updated holds the service versions an update was asked of, so a
	// refused or ineffective update is not asked again.
	updated map[string]bool
	// refresh: an installed service older than this core is asked to
	// update itself at the start, even while the TUN mode is not used (the
	// app was just updated).
	refresh bool
	// protocol is the session's protocol version; programs are the
	// programs that skip the VPN, and udpPorts the UDP ports the core
	// takes, as the service last got them.
	protocol int
	// lastError is kept while the TUN is not wanted, so turning the power
	// off does not erase why TUN failed.
	lastError *service.TunStatus
	programs  []tunapi.Program
	udpPorts  []tunapi.PortRange
	// generation is the engine generation this session started for.
	generation uint64
}

func newTunSync(host tunHost, bundled string) *tunSync {
	return &tunSync{host: host, bundled: bundled, updated: map[string]bool{}}
}

// tunAvailable reports whether this process can run the TUN mode: on
// Windows, Linux, and macOS, with the service installed or beside the core
// to install, and with the core's own connections kept outside the TUN
// (egress.Supported: an older Linux does not let them be).
func tunAvailable() (bundled string, ok bool) {
	switch runtime.GOOS {
	case "windows", "linux", "darwin":
	default:
		return "", false
	}
	if err := egress.Supported(); err != nil {
		logx.Info("app: no TUN mode here: %s", logx.Err(err))
		return "", false
	}
	if exe, err := os.Executable(); err == nil {
		bundled = filepath.Join(filepath.Dir(exe), tunapi.ExeName)
		if _, err := os.Stat(bundled); err != nil {
			bundled = ""
		}
	}
	installed, _ := tunInstalled()
	return bundled, bundled != "" || installed
}

// refreshService asks an installed service that is older than this core
// to update itself from the copy beside the core (connect does), then
// leaves it.
func (t *tunSync) refreshService(ctx context.Context) {
	if installed, _ := tunInstalled(); !installed || t.bundled == "" {
		return
	}
	conn, peer, err := t.connect(ctx)
	if err != nil {
		logx.Warn("the TUN service did not update after the app's update service=%s err=%s", peer.Version, logx.Err(err))
		return
	}
	conn.Close()
}

// run follows the daemon's wish until ctx ends, then closes the TUN.
func (t *tunSync) run(ctx context.Context) {
	tick := time.NewTicker(tunPoll)
	defer tick.Stop()
	t.host.SetTunStatus(service.TunStatus{State: service.TunOff})
	if t.refresh {
		t.refreshService(ctx)
	}
	for {
		wanted := t.host.TunWanted()
		switch {
		case wanted && t.conn != nil && t.host.EngineGeneration() != t.generation:
			// The config switched under a running TUN: restart the
			// session (health-checked again) so no flow stays on the
			// previous generation.
			logx.Info("TUN restarting for the new engine generation")
			t.stop()
		case wanted && t.conn == nil && !time.Now().Before(t.retryAt):
			t.start(ctx)
		case !wanted && t.conn != nil:
			t.stop()
		case !wanted:
			t.failures, t.retryAt = 0, time.Time{}
			if t.lastError != nil {
				t.host.SetTunStatus(*t.lastError)
			} else {
				t.host.SetTunStatus(service.TunStatus{State: service.TunOff})
			}
		}
		t.syncPrograms()
		t.syncUDPPorts()
		var events <-chan tunapi.Message
		if t.conn != nil {
			events = t.events
		}
		select {
		case <-ctx.Done():
			if t.conn != nil {
				t.stop()
			}
			return
		case m, ok := <-events:
			switch {
			case !ok || m.Type == tunapi.TypeFailed:
				t.lost(m, ok)
			case m.Type == tunapi.TypeUDPRefused:
				t.host.NoteRefusedUDP(m.Program, m.Path)
			case m.Type == tunapi.TypeError:
				logx.Warn("the TUN service refused a request: %s", m.Message)
			}
		case <-tick.C:
		}
	}
}

// tunPrograms are the programs that skip the VPN, as the service takes
// them, plus the WARP engine and its Psiphon helper: they are the core's way
// out when WARP is on, and their own connections through the TUN would loop
// back into it. The engine/helper entries use the exact canonical path only
// (symlinks resolved, no name or pattern identity), and a user entry for the
// same canonical path is not duplicated or downgraded to UDP-only.
func tunPrograms(programs []config.TunProgram) []tunapi.Program {
	out := make([]tunapi.Program, 0, len(programs)+2)
	seen := map[string]int{}
	add := func(p tunapi.Program, canonicalName bool) {
		canonical := tunapi.CanonicalProgramPath(p.Path)
		if canonical != "" {
			if canonicalName {
				p.Name = filepath.Base(canonical)
			}
			if i, ok := seen[canonical]; ok {
				// The engine/helper bypass is for all traffic; a user
				// UDP-only entry for the same file must not narrow it.
				if !p.UDPOnly {
					out[i].UDPOnly = false
				}
				return
			}
			seen[canonical] = len(out)
			p.Path = canonical
		}
		out = append(out, p)
	}
	for _, p := range programs {
		add(tunapi.Program{Name: p.Name, Path: p.Path, UDPOnly: p.UDPOnly}, false)
	}
	if bin, ok := warp.Binary(); ok {
		add(tunapi.Program{Name: filepath.Base(bin), Path: bin}, true)
	}
	if helper, ok := warp.HelperBinary(); ok {
		add(tunapi.Program{Name: filepath.Base(helper), Path: helper}, true)
	}
	return out
}

// syncPrograms gives a running TUN the programs that skip the VPN again
// when they changed (protocol 2; the reply comes with the events).
func (t *tunSync) syncPrograms() {
	if t.conn == nil || t.protocol < 2 {
		return
	}
	programs := tunPrograms(t.host.TunPrograms())
	if slices.Equal(programs, t.programs) {
		return
	}
	// A failed send ends the connection, and the events say so.
	if t.conn.Send(tunapi.Message{Type: tunapi.TypePrograms, Programs: programs}) == nil {
		t.programs = programs
		logx.Info("TUN: programs that skip the VPN updated count=%d", len(programs))
	}
}

// tunUDPPorts are the UDP ports the core takes, as the service takes them.
func tunUDPPorts(ports []proxy.PortRange) []tunapi.PortRange {
	out := make([]tunapi.PortRange, 0, len(ports))
	for _, r := range ports {
		out = append(out, tunapi.PortRange{From: r.From, To: r.To})
	}
	return out
}

// syncUDPPorts gives a running TUN the UDP ports the core takes again when
// they changed (protocol 4): WARP started or stopped carrying the
// connections, and with them UDP to any port. An older service keeps the
// ports it opened with.
func (t *tunSync) syncUDPPorts() {
	if t.conn == nil || t.protocol < 4 {
		return
	}
	ports := tunUDPPorts(t.host.TunUDPPorts())
	if slices.Equal(ports, t.udpPorts) {
		return
	}
	if t.conn.Send(tunapi.Message{Type: tunapi.TypeUDPPorts, UDPPorts: ports}) == nil {
		t.udpPorts = ports
		logx.Info("TUN: UDP ports through the VPN updated ranges=%d", len(ports))
	}
}

// tunError is why a start failed, with its status code.
type tunError struct {
	code string
	err  error
}

func (e *tunError) Error() string { return e.err.Error() }
func (e *tunError) Unwrap() error { return e.err }

func failed(code string, format string, args ...any) error {
	return &tunError{code: code, err: fmt.Errorf(format, args...)}
}

// start opens and routes the TUN.
func (t *tunSync) start(ctx context.Context) {
	t.host.SetTunStatus(service.TunStatus{State: service.TunStarting})
	conn, peer, err := t.connect(ctx)
	if err != nil {
		t.fail(err, "")
		return
	}
	serviceVersion := peer.Version
	addr, user, password, err := t.host.OpenTunListener()
	if err != nil {
		conn.Close()
		t.fail(failed(service.TunCodeFailed, "opening the TUN listener: %w", err), serviceVersion)
		return
	}
	// A service of an older protocol ignores the programs, or the UDP.
	programs := tunPrograms(t.host.TunPrograms())
	udpPorts := tunUDPPorts(t.host.TunUDPPorts())
	// tun.mtu; a service of an older protocol keeps its own.
	reply, err := t.ask(conn, tunapi.Message{Type: tunapi.TypeOpen, Proxy: addr, Username: user, Password: password, Programs: programs, UDPPorts: udpPorts, MTU: t.host.TunMTU()})
	if err == nil && (reply.Type != tunapi.TypeOpened || reply.Interface == nil) {
		err = fmt.Errorf("unexpected reply %q", reply.Type)
	}
	if err != nil {
		conn.Close()
		t.host.CloseTunListener()
		code := service.TunCodeFailed
		var e *tunapi.Error
		if errors.As(err, &e) {
			switch e.Code {
			case tunapi.CodeBusy:
				code = service.TunCodeBusy
			case tunapi.CodeNoDriver:
				code = service.TunCodeNoDriver
			}
		}
		t.fail(&tunError{code: code, err: err}, serviceVersion)
		return
	}
	iface := reply.Interface
	// The core's connections leave outside the adapter before anything is
	// routed into it: the sessions to Mozilla opened before it are
	// replaced by bound ones.
	setTun(iface.Index, iface.LUID)
	t.host.ReconnectUpstream()
	if reply, err = t.ask(conn, tunapi.Message{Type: tunapi.TypeRoute}); err == nil && reply.Type != tunapi.TypeRouted {
		err = fmt.Errorf("unexpected reply %q", reply.Type)
	}
	if err != nil {
		// The service took the adapter down with the failed route.
		conn.Close()
		clearTun()
		t.host.CloseTunListener()
		t.fail(failed(service.TunCodeFailed, "%w", err), serviceVersion)
		return
	}
	// Adapter-up is not on: DNS and TCP must really pass through the TUN
	// before TunOn is declared.
	if err := tunHealthCheck(ctx); err != nil {
		conn.Close()
		clearTun()
		t.host.CloseTunListener()
		t.fail(failed(service.TunCodeFailed, "TUN traffic health check failed: %w", err), serviceVersion)
		return
	}
	events := make(chan tunapi.Message, 4)
	go func() {
		defer close(events)
		for {
			m, err := conn.Receive()
			if err != nil {
				return
			}
			events <- m
		}
	}()
	t.conn, t.events = conn, events
	t.generation = t.host.EngineGeneration()
	t.protocol, t.programs, t.udpPorts = tunapi.Common(peer.Protocol, peer.MinProtocol), programs, udpPorts
	t.failures, t.retryAt = 0, time.Time{}
	t.lastError = nil
	logx.Info("TUN on adapter=%q index=%d", iface.Name, iface.Index)
	t.host.SetTunStatus(service.TunStatus{State: service.TunOn, ServiceVersion: serviceVersion})
}

// connect says hello to the service, updating it first when it is older
// than this core, and returns the connection and the service's hello (its
// version and protocols; the version alone after a failure).
func (t *tunSync) connect(ctx context.Context) (*tunapi.Conn, tunapi.Message, error) {
	for attempt := 0; ; attempt++ {
		conn, hello, err := t.dialHello(ctx)
		if err != nil {
			return nil, tunapi.Message{}, err
		}
		peer := tunapi.Message{Version: hello.Version}
		incompatible := hello.Type == tunapi.TypeError
		if incompatible && hello.MinProtocol > tunapi.Protocol {
			conn.Close()
			return nil, peer, failed(service.TunCodeAppOutdated, "the TUN service %s is newer than this app %s", hello.Version, version.Current)
		}
		older := incompatible || version.Newer(version.Current, hello.Version)
		if !older {
			return conn, hello, nil
		}
		if attempt > 0 || t.bundled == "" || t.updated[hello.Version] {
			conn.Close()
			return nil, peer, failed(service.TunCodeOutdated, "the TUN service %s is older than this app %s; reinstall it", hello.Version, version.Current)
		}
		if !bundledTunTrusted() {
			conn.Close()
			return nil, peer, failed(service.TunCodeFailed, "the bundled TUN executable signature could not be verified; reinstall the app")
		}
		t.updated[hello.Version] = true
		logx.Info("updating the TUN service from=%s to=%s", hello.Version, version.Current)
		reply, err := t.ask(conn, tunapi.Message{Type: tunapi.TypeUpdate, Path: t.bundled})
		if err == nil && reply.Type != tunapi.TypeUpdating {
			err = fmt.Errorf("unexpected reply %q", reply.Type)
		}
		if err != nil {
			logx.Warn("the TUN service did not update itself err=%s", logx.Err(err))
			conn.Close()
			// A rejected self-update means the installed service is stale or
			// broken: report outdated so the app force-reinstalls it, instead
			// of silently running the old service forever.
			return nil, peer, failed(service.TunCodeOutdated, "the TUN service %s is older than this app and did not update: %w", hello.Version, err)
		}
		conn.Close()
		if err := t.waitForService(ctx); err != nil {
			return nil, tunapi.Message{}, err
		}
	}
}

// dialHello connects and says hello; the reply is the service's hello, or
// an error naming its protocol range.
func (t *tunSync) dialHello(ctx context.Context) (*tunapi.Conn, tunapi.Message, error) {
	dctx, cancel := context.WithTimeout(ctx, 5*time.Second)
	raw, err := tunDial(dctx)
	cancel()
	if err != nil {
		switch {
		case errors.Is(err, tunapi.ErrNotAllowed):
			return nil, tunapi.Message{}, failed(service.TunCodeMissing, "%w", err)
		case errors.Is(err, tunapi.ErrNoService):
			if installed, ierr := tunInstalled(); ierr == nil && !installed {
				return nil, tunapi.Message{}, failed(service.TunCodeMissing, "the TUN service is not installed")
			}
			return nil, tunapi.Message{}, failed(service.TunCodeNotRunning, "%w", err)
		}
		return nil, tunapi.Message{}, failed(service.TunCodeFailed, "connecting to the TUN service: %w", err)
	}
	conn := tunapi.NewConn(raw)
	reply, err := t.ask(conn, tunapi.Hello(version.Current))
	var e *tunapi.Error
	if errors.As(err, &e) && e.Code == tunapi.CodeProtocol {
		return conn, tunapi.Message{Type: tunapi.TypeError, Code: e.Code, Protocol: e.Protocol, MinProtocol: e.MinProtocol, Version: e.Version}, nil
	}
	if errors.As(err, &e) && e.Code == tunapi.CodeNotVerified {
		conn.Close()
		return nil, tunapi.Message{}, failed(service.TunCodeFailed, "the TUN service refused this core because its signature could not be verified; reinstall the app")
	}
	if errors.As(err, &e) && e.Code == tunapi.CodeNotAllowed {
		// Installed by another user of this computer (a Unix socket): the
		// app installs it for this one too.
		conn.Close()
		return nil, tunapi.Message{}, failed(service.TunCodeMissing, "%w", tunapi.ErrNotAllowed)
	}
	if err == nil && reply.Type != tunapi.TypeHello {
		err = fmt.Errorf("unexpected reply %q", reply.Type)
	}
	if err != nil {
		conn.Close()
		return nil, tunapi.Message{}, failed(service.TunCodeFailed, "talking to the TUN service: %w", err)
	}
	return conn, reply, nil
}

// waitForService waits for an updated service to answer.
func (t *tunSync) waitForService(ctx context.Context) error {
	deadline := time.Now().Add(tunRestartWait)
	for {
		dctx, cancel := context.WithTimeout(ctx, 2*time.Second)
		raw, err := tunDial(dctx)
		cancel()
		if err == nil {
			conn := tunapi.NewConn(raw)
			_ = raw.SetDeadline(time.Now().Add(2 * time.Second))
			err = conn.Send(tunapi.Hello(version.Current))
			var reply tunapi.Message
			if err == nil {
				reply, err = conn.Receive()
			}
			raw.Close()
			if err == nil && reply.Type == tunapi.TypeHello && !version.Newer(version.Current, reply.Version) {
				return nil
			}
			if err == nil {
				err = fmt.Errorf("the TUN service still answers as version %s", reply.Version)
			}
		}
		if ctx.Err() != nil || time.Now().After(deadline) {
			return failed(service.TunCodeNotRunning, "the TUN service did not come back after updating: %w", err)
		}
		time.Sleep(300 * time.Millisecond)
	}
}

// ask sends m and returns the reply, as an error when it is one.
func (t *tunSync) ask(conn *tunapi.Conn, m tunapi.Message) (tunapi.Message, error) {
	_ = conn.Raw().SetDeadline(time.Now().Add(tunReplyTimeout))
	defer conn.Raw().SetDeadline(time.Time{})
	if err := conn.Send(m); err != nil {
		return tunapi.Message{}, err
	}
	reply, err := conn.Receive()
	if err != nil {
		return tunapi.Message{}, err
	}
	if err := tunapi.AsError(reply); err != nil {
		return reply, err
	}
	return reply, nil
}

// stop closes the TUN, then lets the core's connections use the routes
// again: the service removed them first.
func (t *tunSync) stop() {
	conn, events := t.conn, t.events
	t.conn, t.events = nil, nil
	_ = conn.Raw().SetWriteDeadline(time.Now().Add(5 * time.Second))
	if conn.Send(tunapi.Message{Type: tunapi.TypeClose}) == nil {
		deadline := time.After(10 * time.Second)
	wait:
		for {
			select {
			case m, ok := <-events:
				if !ok || m.Type == tunapi.TypeClosed {
					break wait
				}
			case <-deadline:
				break wait
			}
		}
	}
	conn.Close()
	for range events {
	}
	clearTun()
	t.host.CloseTunListener()
	logx.Info("TUN off")
	t.host.SetTunStatus(service.TunStatus{State: service.TunOff})
}

// lost ends a TUN that stopped by itself (m, when ok, says why) and
// schedules another start.
func (t *tunSync) lost(m tunapi.Message, ok bool) {
	conn := t.conn
	t.conn, t.events = nil, nil
	conn.Close()
	clearTun()
	t.host.CloseTunListener()
	message := "the TUN service stopped"
	if ok && m.Message != "" {
		message = m.Message
	}
	logx.Warn("the TUN stopped by itself: %s", message)
	t.failures++
	t.retryAt = time.Now().Add(tunRetryDelay(service.TunCodeLost, t.failures))
	status := service.TunStatus{State: service.TunError, Code: service.TunCodeLost, Message: message}
	t.lastError = &status
	t.host.SetTunStatus(status)
}

// fail reports a start that failed and when the next one is.
func (t *tunSync) fail(err error, serviceVersion string) {
	code := service.TunCodeFailed
	var te *tunError
	if errors.As(err, &te) {
		code = te.code
	}
	t.failures++
	t.retryAt = time.Now().Add(tunRetryDelay(code, t.failures))
	if code != service.TunCodeMissing || t.failures == 1 {
		logx.Warn("starting the TUN failed code=%s err=%s", code, logx.Err(err))
	}
	status := service.TunStatus{State: service.TunError, Code: code, Message: err.Error(), ServiceVersion: serviceVersion}
	t.lastError = &status
	t.host.SetTunStatus(status)
}

// tunRetryDelay is the wait before the next start after failures: short
// while the app installs the service, longer for what retrying rarely
// fixes. Tests replace it.
var tunRetryDelay = func(code string, failures int) time.Duration {
	switch code {
	case service.TunCodeMissing:
		return 2 * time.Second
	case service.TunCodeAppOutdated, service.TunCodeOutdated, service.TunCodeNoDriver:
		return time.Minute
	case service.TunCodeBusy, service.TunCodeNotRunning:
		return 5 * time.Second
	}
	return min(5*time.Second<<min(failures-1, 4), time.Minute)
}
