package warp

import (
	"context"
	"errors"
	"fmt"
	"net"
	"strings"
	"testing"
	"time"
)

func TestPickPortBlockDistinctAndOccupied(t *testing.T) {
	ports, err := pickPortBlock(2)
	if err != nil {
		t.Fatal(err)
	}
	if ports[0] == ports[1] {
		t.Fatalf("same port %v", ports)
	}
	// Occupy DefaultPort+1: block must move, never reuse occupied.
	ln, err := net.Listen("tcp", fmt.Sprintf("127.0.0.1:%d", DefaultPort+1))
	if err != nil {
		t.Skip(err)
	}
	defer ln.Close()
	ports, err = pickPortBlock(2)
	if err != nil {
		t.Fatal(err)
	}
	for _, p := range ports {
		if p == ln.Addr().String() {
			t.Fatalf("occupied port reused %v", ports)
		}
	}
}
func TestBuildLaunchBindConflictAndHandshake(t *testing.T) {
	cfg := DefaultAetherConfig()
	cfg.Route = RouteWarpPsiphon
	_, err := BuildLaunch(cfg, LaunchOptions{BindAddr: "127.0.0.1:1", PsiphonBind: "127.0.0.1:1", HelperPath: "/nope", ConfigPath: "/nope"})
	var e *Error
	if !errors.As(err, &e) || e.Code != "bind_conflict" {
		t.Fatalf("err=%v", err)
	}
	cfg = DefaultAetherConfig()
	cfg.Route = RouteWarp
	cfg.Common.ExitLoc = "DE"
	cfg.Masque.Transport = TransportH3
	cfg.Masque.Endpoint = ""
	// helper/config missing must fail closed before launch
	_, err = BuildLaunch(cfg, LaunchOptions{BindAddr: "127.0.0.1:1", HandshakeVia: "DE"})
	if err == nil {
		t.Fatal("handshake without helper/config accepted")
	}
}
func TestExitAttemptsLadder(t *testing.T) {
	cfg := DefaultAetherConfig()
	cfg.Route = RouteWarp
	cfg.Common.ExitLoc = "NL"
	a := exitAttempts(cfg, true)
	if len(a) != 3 || a[0].method != "direct" || a[1].method != "handshake-via" || a[2].method != "nat64" {
		t.Fatalf("%+v", a)
	}
	if a[0].cfg.Masque.Endpoint != "" || a[0].cfg.Common.QuickReconnect {
		t.Fatal("direct not fresh")
	}
	if a[1].cfg.Masque.Transport != TransportH3 || a[1].handshake != "NL" {
		t.Fatal("handshake variant")
	}
	if a[2].cfg.Protocol != ProtocolGool || a[2].cfg.Gool.NAT64 != "NL" {
		t.Fatal("nat64 variant")
	}
	if cfg.Masque.Endpoint == "" || !cfg.Common.QuickReconnect {
		t.Fatal("saved cfg mutated")
	}
	cfg.Common.ExitLoc = "DE"
	a = exitAttempts(cfg, false)
	if len(a) != 1 {
		t.Fatalf("unentitled/non-nat64 attempts %+v", a)
	}
}
func TestWarpPsiphonDistinctBindsAndEngineExited(t *testing.T) {
	m := freezeManager(t)
	m.probeTimeout = 200 * time.Millisecond
	m.probeEvery = 10 * time.Millisecond
	var launch Launch
	m.probe = func(context.Context, string) (string, error) { return "", errors.New("dead") }
	m.starter = func(l Launch, _ string, onLine func(string), onExit func()) (runningProcess, error) {
		launch = l
		onLine("ERROR bind address already in use")
		go onExit()
		return &freezeProc{}, nil
	}
	cfg := freezeCfg(RouteWarpPsiphon, ProtocolMASQUE)
	err := m.Switch(context.Background(), cfg)
	var e *Error
	if !errors.As(err, &e) || e.Code != "bind_conflict" {
		t.Fatalf("err=%v", err)
	}
	args := strings.Join(launch.Args, " ")
	if !strings.Contains(args, "--psiphon-bind 127.0.0.1:") || launch.ExitAddr == "" || launch.BindAddr == launch.ExitAddr {
		t.Fatalf("launch %+v", launch)
	}
}
func TestExitLadderHandshakeSuccessAndUnavailable(t *testing.T) {
	m := freezeManager(t)
	m.probeTimeout = 150 * time.Millisecond
	m.probeEvery = 10 * time.Millisecond
	starts := 0
	m.starter = func(Launch, string, func(string), func()) (runningProcess, error) {
		starts++
		return &freezeProc{}, nil
	}
	m.probe = func(context.Context, string) (string, error) {
		if starts >= 2 {
			return "DE", nil
		}
		return "TR", nil
	}
	cfg := freezeCfg(RouteWarp, ProtocolMASQUE)
	cfg.Common.ExitLoc = "DE"
	if err := m.Switch(context.Background(), cfg); err != nil {
		t.Fatal(err)
	}
	if starts != 2 || m.Status().ActualRegion != "DE" {
		t.Fatalf("starts=%d status=%+v", starts, m.Status())
	}
	if m.cachedExitMethod("DE") != "handshake-via" {
		t.Fatal("method not cached")
	}
	// All attempts wrong country -> honest unavailable, no silent fallback.
	m2 := freezeManager(t)
	m2.probeTimeout = 60 * time.Millisecond
	m2.probeEvery = 10 * time.Millisecond
	m2.starter = func(Launch, string, func(string), func()) (runningProcess, error) { return &freezeProc{}, nil }
	m2.probe = func(context.Context, string) (string, error) { return "TR", nil }
	err := m2.Switch(context.Background(), cfg)
	var e *Error
	if !errors.As(err, &e) || e.Code != "exit_loc_unavailable" {
		t.Fatalf("err=%v", err)
	}
}
