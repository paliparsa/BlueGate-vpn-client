package warp

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func TestRenewWarpKeySwapAndRollback(t *testing.T) {
	dir := t.TempDir()
	m := NewSessionManager(dir, nil)
	for _, name := range identityFiles {
		if err := os.WriteFile(filepath.Join(dir, name), []byte("old-"+name), 0o600); err != nil {
			t.Fatal(err)
		}
	}
	_ = os.WriteFile(filepath.Join(dir, "aether-masque-lastconn.toml"), []byte("last"), 0o600)

	// No confirmation, no renewal.
	if err := m.RenewWarpKey(context.Background(), false); err == nil {
		t.Fatal("renewal without confirmation accepted")
	}
	// Registration failure keeps the old key.
	m.registerFn = func(context.Context, string) error {
		return &Error{Code: "warp_key_register_failed", Msg: "failed"}
	}
	if err := m.RenewWarpKey(context.Background(), true); err == nil {
		t.Fatal("failed registration accepted")
	}
	data, _ := os.ReadFile(filepath.Join(dir, "aether-masque.toml"))
	if string(data) != "old-aether-masque.toml" {
		t.Fatalf("old key lost on failure: %q", data)
	}
	if m.Status().Actions.RenewWarpKey.State != "error" {
		t.Fatalf("renewal status: %+v", m.Status().Actions)
	}
	// Success swaps every identity and clears lastconn.
	m.registerFn = func(_ context.Context, tmp string) error {
		for _, name := range identityFiles {
			if err := os.WriteFile(filepath.Join(tmp, name), []byte("new-"+name), 0o600); err != nil {
				return err
			}
		}
		return nil
	}
	if err := m.RenewWarpKey(context.Background(), true); err != nil {
		t.Fatal(err)
	}
	data, _ = os.ReadFile(filepath.Join(dir, "aether-masque.toml"))
	if string(data) != "new-aether-masque.toml" {
		t.Fatalf("new key not swapped: %q", data)
	}
	if _, err := os.Stat(filepath.Join(dir, "aether-masque-lastconn.toml")); !os.IsNotExist(err) {
		t.Fatal("lastconn kept after renewal")
	}
	if m.Status().Actions.RenewWarpKey.State != "done" {
		t.Fatalf("renewal status: %+v", m.Status().Actions)
	}
	// Status never carries key material.
	if strings.Contains(m.Status().Identity, "new-") {
		t.Fatal("key material in status")
	}
}

func waitScan(t *testing.T, m *SessionManager) ScanStatus {
	t.Helper()
	deadline := time.Now().Add(5 * time.Second)
	for time.Now().Before(deadline) {
		scan := m.Status().Actions.ScanEndpoints
		if scan.State != "running" && scan.State != "idle" {
			return scan
		}
		time.Sleep(2 * time.Millisecond)
	}
	t.Fatalf("scan never finished: %+v", m.Status().Actions.ScanEndpoints)
	return ScanStatus{}
}

func scanTestManager(t *testing.T, lines []string, probeCountry string) (*SessionManager, *fakeProc, *[]Launch) {
	t.Helper()
	m := NewSessionManager(t.TempDir(), nil)
	m.probeEvery = time.Millisecond
	m.killWait = time.Millisecond
	proc := &fakeProc{}
	launches := &[]Launch{}
	m.starter = func(launch Launch, _ string, onLine func(string), _ func()) (runningProcess, error) {
		*launches = append(*launches, launch)
		for _, line := range lines {
			onLine(line)
		}
		return proc, nil
	}
	m.probe = func(context.Context, string) (string, error) { return probeCountry, nil }
	return m, proc, launches
}

// One pinned run per protocol: endpoint(s) blanked, route warp,
// quick-reconnect off, every other pencil value preserved.
func TestScanConfigLaunchPerProtocol(t *testing.T) {
	for _, protocol := range ProtocolOrder {
		cfg := DefaultAetherConfig() // warp-psiphon, quick-reconnect on
		cfg.Protocol = protocol
		cfg.Common.Scan = ScanThorough
		cfg.Common.IPVersion = IPVersionBoth
		cfg.Common.Obfuscation = ObfuscationGFW
		cfg.Common.DNS = []string{"1.1.1.1"}
		cfg.Common.ExitLoc = "DE"
		settings := cfg.settingsFor(protocol)
		switch protocol {
		case ProtocolGoolClassic, ProtocolMim, ProtocolGool:
			settings.OuterEndpoint = "162.159.198.2:443"
			settings.InnerEndpoint = "162.159.198.1:2408"
		default:
			settings.Endpoint = "162.159.198.60:500"
		}
		if protocol != ProtocolMASQUE {
			settings.KeepaliveSeconds = 25
		}
		if protocol == ProtocolMASQUE || protocol == ProtocolMim || protocol == ProtocolGool {
			settings.Transport = TransportH2
			settings.SNI = "www.cloudflare.com"
			settings.Fragment = true
			settings.FragmentSize = 100
			settings.ECH = ECHAuto
		}
		if protocol == ProtocolGool {
			settings.NAT64 = NAT64Off
		}
		cfg.setSettings(protocol, settings)
		cfg, err := cfg.Normalize()
		if err != nil {
			t.Fatalf("%s normalize: %v", protocol, err)
		}
		scanCfg, err := scanConfig(cfg)
		if err != nil {
			t.Fatalf("%s scanConfig: %v", protocol, err)
		}
		if scanCfg.Route != RouteWarp || scanCfg.Common.QuickReconnect {
			t.Fatalf("%s route/quick-reconnect: %+v", protocol, scanCfg.Common)
		}
		got := scanCfg.Settings()
		switch protocol {
		case ProtocolGoolClassic, ProtocolMim:
			if got.OuterEndpoint != "" || got.InnerEndpoint != "" {
				t.Fatalf("%s hops not blanked: %+v", protocol, got)
			}
		case ProtocolGool:
			if got.OuterEndpoint != "" || got.InnerEndpoint != "162.159.198.1:2408" {
				t.Fatalf("gool outer/inner: %+v", got)
			}
		default:
			if got.Endpoint != "" {
				t.Fatalf("%s endpoint not blanked: %+v", protocol, got)
			}
		}
		launch, err := BuildLaunch(scanCfg, LaunchOptions{BindAddr: "127.0.0.1:9"})
		if err != nil {
			t.Fatalf("%s launch: %v", protocol, err)
		}
		args := strings.Join(launch.Args, " ")
		for _, banned := range []string{
			"--psiphon", "--quick-reconnect ", "162.159.198.60:500", "162.159.198.2:443",
		} {
			if strings.Contains(args+" ", banned) {
				t.Fatalf("%s launch carries %q: %s", protocol, banned, args)
			}
		}
		wants := []string{
			"--no-quick-reconnect", "--scan thorough", "--ip both",
			"--noize gfw", "--dns 1.1.1.1", "--exit-loc DE",
		}
		if protocol != ProtocolMASQUE {
			wants = append(wants, "--keepalive 25")
		}
		for _, want := range wants {
			if !strings.Contains(args, want) {
				t.Fatalf("%s launch missing %q: %s", protocol, want, args)
			}
		}
		if !strings.Contains(strings.Join(launch.Env, " "), "AETHER_PSIPHON=off") {
			t.Fatalf("%s env: %v", protocol, launch.Env)
		}
		switch protocol {
		case ProtocolGool:
			for _, want := range []string{"--gool-peer 162.159.198.1:2408", "--nat64 off",
				"--masque-sni www.cloudflare.com", "--fragment", "--ech auto"} {
				if !strings.Contains(args, want) {
					t.Fatalf("gool launch missing %q: %s", want, args)
				}
			}
		case ProtocolMASQUE, ProtocolMim:
			for _, want := range []string{
				"--masque-sni www.cloudflare.com", "--fragment", "--ech auto",
			} {
				if !strings.Contains(args, want) {
					t.Fatalf("%s launch missing %q: %s", protocol, want, args)
				}
			}
		}
		if protocol != ProtocolGool && strings.Contains(args, "162.159.198.1:2408") {
			t.Fatalf("%s launch kept inner endpoint: %s", protocol, args)
		}
	}
	// Opener (h3 only) is preserved too.
	cfg := DefaultAetherConfig()
	cfg.Masque.Transport = TransportH3
	cfg.Masque.Opener = "stun"
	scanCfg, err := scanConfig(cfg)
	if err != nil {
		t.Fatal(err)
	}
	launch, err := BuildLaunch(scanCfg, LaunchOptions{BindAddr: "127.0.0.1:9"})
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(strings.Join(launch.Args, " "), "--opener stun") {
		t.Fatalf("opener not preserved: %v", launch.Args)
	}
}

func TestParseScanLineStrict(t *testing.T) {
	cases := []struct {
		protocol, line string
		want           scanFound
	}{
		{ProtocolMASQUE, "[INFO] using cloudflare edge 162.159.198.60:500",
			scanFound{endpoint: "162.159.198.60:500"}},
		{ProtocolWG, "selected WG gateway [2606:4700:d0::a29f:c001]:2408 done",
			scanFound{endpoint: "[2606:4700:d0::a29f:c001]:2408"}},
		// No selection marker: an address alone is never saved.
		{ProtocolMASQUE, "dialing 162.159.198.60:500 now", scanFound{}},
		// Hostnames, bad ports, leading zeros, zones: rejected.
		{ProtocolMASQUE, "selected gateway example.com:443", scanFound{}},
		{ProtocolMASQUE, "selected gateway 162.159.198.60:99999", scanFound{}},
		{ProtocolMASQUE, "selected gateway 162.159.198.060:500", scanFound{}},
		{ProtocolMASQUE, "selected gateway [fe80::1%eth0]:500", scanFound{}},
		{ProtocolMASQUE, "selected gateway 999.159.198.60:500", scanFound{}},
		// Two addresses in one line: ambiguous, ignored.
		{ProtocolMASQUE, "selected 162.159.198.60:500 over 162.159.198.2:443", scanFound{}},
		// Pair protocols need the hop named.
		{ProtocolMim, "selected gateway 162.159.198.60:500", scanFound{}},
		{ProtocolMim, "selected outer gateway 162.159.198.60:500",
			scanFound{outer: "162.159.198.60:500"}},
		{ProtocolGoolClassic, "inner endpoint chosen: 162.159.198.1:2408",
			scanFound{inner: "162.159.198.1:2408"}},
		{ProtocolMim, "selected outer and inner 162.159.198.60:500", scanFound{}},
		// WG-over-MASQUE scans the outer hop only.
		{ProtocolGool, "selected inner gateway 162.159.198.1:2408", scanFound{}},
		{ProtocolGool, "using cloudflare edge 162.159.198.60:500",
			scanFound{outer: "162.159.198.60:500"}},
		// Single-endpoint protocols ignore hop-labeled lines.
		{ProtocolMASQUE, "selected outer gateway 162.159.198.60:500", scanFound{}},
	}
	for _, tc := range cases {
		var found scanFound
		parseScanLine(tc.protocol, tc.line, &found)
		if found != tc.want {
			t.Fatalf("%s %q: got %+v want %+v", tc.protocol, tc.line, found, tc.want)
		}
	}
	// A pair completes only with both hops, different endpoints.
	pair := scanFound{outer: "162.159.198.60:500"}
	if pair.complete(ProtocolMim) {
		t.Fatal("half pair complete")
	}
	pair.inner = pair.outer
	if pair.complete(ProtocolMim) {
		t.Fatal("same-endpoint pair complete")
	}
	pair.inner = "162.159.198.1:2408"
	if !pair.complete(ProtocolMim) {
		t.Fatal("full pair incomplete")
	}
}

// Found: probe-verified selection auto-saves; the engine is killed.
func TestEndpointScanFoundAutoSaves(t *testing.T) {
	m, proc, launches := scanTestManager(t,
		[]string{"[INFO] using cloudflare edge 162.159.197.2:443"}, "DE")
	var saved *AetherConfig
	m.SetScanSaver(func(cfg AetherConfig) error { saved = &cfg; return nil })
	cfg := DefaultAetherConfig()
	if _, err := m.StartEndpointScan(ScanRequest{Config: cfg}); err != nil {
		t.Fatal(err)
	}
	scan := waitScan(t, m)
	if scan.State != "found" || scan.Endpoint != "162.159.197.2:443" || scan.ElapsedMS < 0 {
		t.Fatalf("scan: %+v", scan)
	}
	if saved == nil || saved.Masque.Endpoint != "162.159.197.2:443" ||
		saved.Route != cfg.Route || !saved.Common.QuickReconnect {
		t.Fatalf("saved: %+v", saved)
	}
	if len(*launches) != 1 {
		t.Fatalf("launches: %d, want exactly one pinned run", len(*launches))
	}
	if !proc.killed {
		t.Fatal("scan engine not killed after found")
	}
}

// Pair protocol: both hops found and saved together.
func TestEndpointScanPairAutoSaves(t *testing.T) {
	m, _, _ := scanTestManager(t, []string{
		"selected outer gateway 162.159.198.2:443",
		"selected inner gateway 162.159.198.1:2408",
	}, "NL")
	var saved *AetherConfig
	m.SetScanSaver(func(cfg AetherConfig) error { saved = &cfg; return nil })
	cfg := DefaultAetherConfig()
	cfg.Protocol = ProtocolMim
	cfg.Mim.OuterEndpoint = "162.159.198.60:500"
	cfg.Mim.InnerEndpoint = "162.159.198.60:2408"
	if _, err := m.StartEndpointScan(ScanRequest{Config: cfg}); err != nil {
		t.Fatal(err)
	}
	scan := waitScan(t, m)
	if scan.State != "found" || scan.OuterEndpoint != "162.159.198.2:443" ||
		scan.InnerEndpoint != "162.159.198.1:2408" {
		t.Fatalf("scan: %+v", scan)
	}
	if saved == nil || saved.Mim.OuterEndpoint != "162.159.198.2:443" ||
		saved.Mim.InnerEndpoint != "162.159.198.1:2408" {
		t.Fatalf("saved: %+v", saved)
	}
}

// Exit-location filter: a probed exit outside it (or unknown) is
// never saved; the previous endpoint stays.
func TestEndpointScanExitLocMismatchKeepsPrevious(t *testing.T) {
	for _, country := range []string{"NL", ""} {
		m, _, _ := scanTestManager(t,
			[]string{"using cloudflare edge 162.159.197.2:443"}, country)
		saves := 0
		m.SetScanSaver(func(AetherConfig) error { saves++; return nil })
		cfg := DefaultAetherConfig()
		cfg.Common.ExitLoc = "DE"
		if _, err := m.StartEndpointScan(ScanRequest{Config: cfg}); err != nil {
			t.Fatal(err)
		}
		scan := waitScan(t, m)
		if scan.State != "not-found" || scan.ErrorCode != "scan_exit_loc_mismatch" || saves != 0 {
			t.Fatalf("country %q scan %+v saves %d", country, scan, saves)
		}
	}
	// Matching exit location saves.
	m, _, _ := scanTestManager(t,
		[]string{"using cloudflare edge 162.159.197.2:443"}, "DE")
	saves := 0
	m.SetScanSaver(func(AetherConfig) error { saves++; return nil })
	cfg := DefaultAetherConfig()
	cfg.Common.ExitLoc = "DE"
	if _, err := m.StartEndpointScan(ScanRequest{Config: cfg}); err != nil {
		t.Fatal(err)
	}
	if scan := waitScan(t, m); scan.State != "found" || saves != 1 {
		t.Fatalf("matching exit-loc scan %+v saves %d", scan, saves)
	}
}

// Cancel kills the engine tree and keeps the previous endpoint; a
// second scan while one runs is refused.
func TestEndpointScanCancelAndBusy(t *testing.T) {
	m, proc, _ := scanTestManager(t, nil, "DE")
	saves := 0
	m.SetScanSaver(func(AetherConfig) error { saves++; return nil })
	cfg := DefaultAetherConfig()
	if _, err := m.StartEndpointScan(ScanRequest{Config: cfg}); err != nil {
		t.Fatal(err)
	}
	if _, err := m.StartEndpointScan(ScanRequest{Config: cfg}); err == nil {
		t.Fatal("second concurrent scan accepted")
	}
	m.CancelAction()
	scan := waitScan(t, m)
	if scan.State != "cancelled" || saves != 0 || !proc.killed {
		t.Fatalf("cancel scan %+v saves %d killed %v", scan, saves, proc.killed)
	}
}

// The outer cap ends a scan that never selects: not-found, no save.
func TestEndpointScanTimeoutNotFound(t *testing.T) {
	m, proc, _ := scanTestManager(t, []string{"scanning gateways..."}, "DE")
	m.scanTimeout = 30 * time.Millisecond
	saves := 0
	m.SetScanSaver(func(AetherConfig) error { saves++; return nil })
	if _, err := m.StartEndpointScan(ScanRequest{Config: DefaultAetherConfig()}); err != nil {
		t.Fatal(err)
	}
	scan := waitScan(t, m)
	if scan.State != "not-found" || scan.ErrorCode != "scan_timeout" || saves != 0 || !proc.killed {
		t.Fatalf("timeout scan %+v saves %d killed %v", scan, saves, proc.killed)
	}
}

// Engine exit before any accepted selection: not-found, no save.
func TestEndpointScanEngineExitNotFound(t *testing.T) {
	m := NewSessionManager(t.TempDir(), nil)
	m.probeEvery = time.Millisecond
	m.killWait = time.Millisecond
	m.starter = func(_ Launch, _ string, _ func(string), onExit func()) (runningProcess, error) {
		go onExit()
		return &fakeProc{}, nil
	}
	m.probe = func(context.Context, string) (string, error) { return "DE", nil }
	saves := 0
	m.SetScanSaver(func(AetherConfig) error { saves++; return nil })
	if _, err := m.StartEndpointScan(ScanRequest{Config: DefaultAetherConfig()}); err != nil {
		t.Fatal(err)
	}
	scan := waitScan(t, m)
	if scan.State != "not-found" || scan.ErrorCode != "scan_not_found" || saves != 0 {
		t.Fatalf("exit scan %+v saves %d", scan, saves)
	}
}

// A selection whose traffic never probes is not saved.
func TestEndpointScanUnprobedSelectionNotSaved(t *testing.T) {
	m, _, _ := scanTestManager(t,
		[]string{"using cloudflare edge 162.159.197.2:443"}, "DE")
	m.probe = func(context.Context, string) (string, error) {
		return "", errors.New("no traffic")
	}
	m.scanTimeout = 40 * time.Millisecond
	saves := 0
	m.SetScanSaver(func(AetherConfig) error { saves++; return nil })
	if _, err := m.StartEndpointScan(ScanRequest{Config: DefaultAetherConfig()}); err != nil {
		t.Fatal(err)
	}
	scan := waitScan(t, m)
	if scan.State != "not-found" || saves != 0 {
		t.Fatalf("unprobed scan %+v saves %d", scan, saves)
	}
}

// Entitlement and connection gates.
func TestEndpointScanGates(t *testing.T) {
	m, _, _ := scanTestManager(t, nil, "DE")
	m.SetEntitled(false)
	if _, err := m.StartEndpointScan(ScanRequest{Config: DefaultAetherConfig()}); err == nil {
		t.Fatal("scan accepted while entitlement closed")
	}
}
