package warp

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"testing"
	"time"
)

type fakeProc struct{ killed bool }

func (f *fakeProc) Kill()       { f.killed = true }
func (f *fakeProc) Wait() error { return nil }

func testManager(t *testing.T, probe func(context.Context, string) (string, error)) *SessionManager {
	t.Helper()
	m := NewSessionManager(t.TempDir(), nil)
	m.probeEvery = time.Millisecond
	m.probe = probe
	m.starter = func(launch Launch, dir string, onLine func(string), onExit func()) (runningProcess, error) {
		onLine("[*] psiphon can leave from: DE NL")
		return &fakeProc{}, nil
	}
	return m
}

func TestSessionSwitchAndRollback(t *testing.T) {
	ok := true
	m := testManager(t, func(context.Context, string) (string, error) {
		if !ok {
			return "", errors.New("no traffic")
		}
		return "DE", nil
	})
	cfg := DefaultAetherConfig()
	cfg.Route = RouteWarp
	if err := m.Switch(context.Background(), cfg); err != nil {
		t.Fatal(err)
	}
	st := m.Status()
	if st.Phase != "connected" || st.ActualRegion != "DE" || len(st.AvailableRegions) != 2 || m.ExitAddr() == "" {
		t.Fatalf("status %+v", st)
	}
	// Candidate fails, previous config rolls back and carries traffic.
	m2 := testManager(t, func(context.Context, string) (string, error) { return "NL", nil })
	m2.probeTimeout = 20 * time.Millisecond
	if err := m2.Switch(context.Background(), cfg); err != nil {
		t.Fatal(err)
	}
	probes := 0
	m2.probe = func(context.Context, string) (string, error) {
		probes++
		if probes < 100 {
			return "", errors.New("candidate down")
		}
		return "NL", nil
	}
	// Candidate probes fail until its deadline; rollback probe then succeeds
	// once the counter passes the candidate's attempts. Force that by
	// flipping after a short delay instead:
	probes = 0
	flip := time.Now().Add(30 * time.Millisecond)
	m2.probe = func(context.Context, string) (string, error) {
		if time.Now().Before(flip) {
			return "", errors.New("candidate down")
		}
		return "NL", nil
	}
	bad2 := cfg
	bad2.Common.Scan = ScanIronclad
	if err := m2.Switch(context.Background(), bad2); err == nil {
		t.Fatal("failing candidate accepted")
	}
	if m2.Status().Phase != "connected" || m2.ExitAddr() == "" {
		t.Fatalf("rollback not connected: %+v", m2.Status())
	}
	m2.SetEntitled(false)
	if m2.ExitAddr() != "" || m2.Status().Phase != "stopped" {
		t.Fatalf("entitlement loss: %+v", m2.Status())
	}
	if err := m2.Switch(context.Background(), cfg); err == nil {
		t.Fatal("switch while unentitled accepted")
	}
}

func TestSessionPsiphonPublicBootstrapWithoutProvider(t *testing.T) {
	dir := t.TempDir()
	helper := filepath.Join(dir, "helper")
	_ = os.WriteFile(helper, []byte("x"), 0o755)
	SetHelperBinary(helper)
	defer SetHelperBinary("")
	m := testManager(t, func(context.Context, string) (string, error) { return "RO", nil })
	cfg := DefaultAetherConfig() // warp-psiphon hidden default
	if err := m.Switch(context.Background(), cfg); err != nil {
		t.Fatal(err)
	}
	st := m.Status()
	if st.Phase != "connected" || st.PsiphonSource != string(SourcePublicBootstrap) || m.ExitAddr() == "" {
		t.Fatalf("public bootstrap status: %+v", st)
	}
	m.Stop()
	if _, err := os.Stat(filepath.Join(m.dir, "authorized", "psiphon-authorized.json")); !os.IsNotExist(err) {
		t.Fatal("public bootstrap config not removed on stop")
	}
}

func TestSessionAuthorizedFilesPrivateAndRemoved(t *testing.T) {
	dir := t.TempDir()
	helper := filepath.Join(dir, "helper")
	_ = os.WriteFile(helper, []byte("x"), 0o755)
	SetHelperBinary(helper)
	defer SetHelperBinary("")
	m := NewSessionManager(filepath.Join(dir, "state"), func() (AuthorizedConfig, error) {
		return AuthorizedConfig{Raw: []byte(`{"PropagationChannelId":"A","SponsorId":"B","RemoteServerListURLs":["https://x"],"RemoteServerListSignaturePublicKey":"K","DisableTactics":true}`)}, nil
	})
	m.probeEvery = time.Millisecond
	m.probe = func(context.Context, string) (string, error) { return "DE", nil }
	var configPath string
	m.starter = func(launch Launch, dir string, onLine func(string), onExit func()) (runningProcess, error) {
		for i, a := range launch.Args {
			if a == "--psiphon-config" {
				configPath = launch.Args[i+1]
			}
		}
		data, err := os.ReadFile(configPath)
		if err != nil || string(data) == "" {
			t.Errorf("config unreadable: %v", err)
		}
		if info, _ := os.Stat(configPath); info.Mode().Perm() != 0o600 {
			t.Errorf("config mode %v", info.Mode().Perm())
		}
		return &fakeProc{}, nil
	}
	cfg := DefaultAetherConfig()
	cfg.Route = RouteWarpPsiphon
	if err := m.Switch(context.Background(), cfg); err != nil {
		t.Fatal(err)
	}
	m.Stop()
	if _, err := os.Stat(configPath); !os.IsNotExist(err) {
		t.Fatal("authorized config not removed on stop")
	}
}

func TestSanitizeLogLine(t *testing.T) {
	if SanitizeLogLine("[+] psiphon reached a server at 1.2.3.4") != "" {
		t.Fatal("server line kept")
	}
	if SanitizeLogLine("socks5 server listening") == "" {
		t.Fatal("ready line dropped")
	}
}

func TestAvailableRegionsPersistAcrossManagers(t *testing.T) {
	dir := t.TempDir()
	m := NewSessionManager(dir, nil)
	m.probeEvery = time.Millisecond
	m.probe = func(context.Context, string) (string, error) { return "DE", nil }
	m.starter = func(launch Launch, dir string, onLine func(string), onExit func()) (runningProcess, error) {
		onLine("[*] psiphon can leave from: DE NL DE xx")
		return &fakeProc{}, nil
	}
	if len(m.Status().AvailableRegions) != 0 {
		t.Fatalf("regions before first connect: %v", m.Status().AvailableRegions)
	}
	cfg := DefaultAetherConfig()
	cfg.Route = RouteWarp
	if err := m.Switch(context.Background(), cfg); err != nil {
		t.Fatal(err)
	}
	m.Stop()
	if got := m.Status().AvailableRegions; len(got) != 2 {
		t.Fatalf("regions after stop: %v", got)
	}
	// A later run knows the countries before connecting again.
	m2 := NewSessionManager(dir, nil)
	if got := m2.Status().AvailableRegions; len(got) != 2 || got[0] != "DE" || got[1] != "NL" {
		t.Fatalf("persisted regions: %v", got)
	}
	info, err := os.Stat(filepath.Join(dir, availableRegionsFile))
	if err != nil || info.Mode().Perm() != 0o600 {
		t.Fatalf("regions file: %v %v", info, err)
	}
	// A damaged or tampered file reads as "not known yet".
	_ = os.WriteFile(filepath.Join(dir, availableRegionsFile), []byte(`{"regions":["DE","evil","DE"]}`), 0o600)
	if got := NewSessionManager(dir, nil).Status().AvailableRegions; len(got) != 1 || got[0] != "DE" {
		t.Fatalf("tampered regions: %v", got)
	}
	_ = os.WriteFile(filepath.Join(dir, availableRegionsFile), []byte("not json"), 0o600)
	if got := NewSessionManager(dir, nil).Status().AvailableRegions; len(got) != 0 {
		t.Fatalf("damaged regions: %v", got)
	}
}
