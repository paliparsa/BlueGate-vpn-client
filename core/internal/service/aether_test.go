package service

import (
	"context"
	"net/http"
	"path/filepath"
	"strings"
	"testing"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/warp"
)

func TestAetherEntitlementArea(t *testing.T) {
	// App-only routes; the daemon re-checks the entitlement itself.
	for _, path := range []string{"/api/aether", "/api/aether/status", "/api/aether/actions"} {
		if got := entitlementArea(http.MethodPost, path); got != "local" {
			t.Fatalf("%s area %q", path, got)
		}
	}
	d := &Daemon{}
	d.RequireEntitlement()
	d.setEntitlements(map[string]bool{"connectCurrent": true}, 9999999999999)
	if d.aetherEntitled() {
		t.Fatal("psiphon open without connectPsiphon")
	}
	if _, err := d.RenewWarpKey(context.Background(), true); err == nil ||
		!strings.Contains(err.Error(), "entitlement_closed") {
		t.Fatalf("renew without entitlement: %v", err)
	}
	if _, err := d.StartEndpointScan(warp.ScanRequest{}); err == nil ||
		!strings.Contains(err.Error(), "entitlement_closed") {
		t.Fatalf("scan without entitlement: %v", err)
	}
	d.setEntitlements(map[string]bool{"connectCurrent": true, "connectPsiphon": true}, 9999999999999)
	if !d.aetherEntitled() {
		t.Fatal("psiphon closed with both areas")
	}
}

func TestAetherModeConfigValid(t *testing.T) {
	cfg := config.Default()
	cfg.Engine.Mode = config.EngineAether
	cfg.Aether = warp.DefaultAetherConfig()
	if err := cfg.Validate(); err != nil {
		t.Fatal(err)
	}
	if !aetherMode(cfg) {
		t.Fatal("aetherMode")
	}
	// Browser settings view carries only the valid redacted placeholder,
	// never the real Aether pencil settings or hidden preset.
	view := settingsForClient(cfg, false)
	if view.Aether.Route != warp.RouteWarp || view.Aether.PsiphonRegion != "auto" ||
		view.Aether.Masque.Endpoint != "" || len(view.Aether.Psiphon.CDNSets) != 0 {
		t.Fatalf("browser settings leaked aether: %+v", view.Aether)
	}
	if err := view.Aether.Validate(); err != nil {
		t.Fatalf("redacted browser aether placeholder invalid: %v", err)
	}
}

func TestSetAetherSettingsRollsBackStoredConfigOnSwitchFailure(t *testing.T) {
	// No engine binary: the live switch fails at once, like a
	// candidate that cannot start.
	warp.SetBinary(filepath.Join(t.TempDir(), "no-aether-here"))
	defer warp.SetBinary("")
	dir := t.TempDir()
	d := &Daemon{paths: DataPaths{Dir: dir, Config: filepath.Join(dir, "config.json")}}
	d.cfg = config.Default()
	d.cfg.Engine.Mode = config.EngineAether
	d.cfg.Aether = warp.DefaultAetherConfig()
	next := warp.DefaultAetherConfig()
	next.Route = warp.RouteWarp
	next.PsiphonRegion = "DE"
	// The live switch runs in the background now: the save returns
	// at once with the busy operation, then the failure rolls the
	// stored settings back.
	st, err := d.SetAetherSettings(next)
	if err != nil {
		t.Fatal(err)
	}
	if !st.Busy {
		t.Fatalf("save did not start a background switch: %+v", st)
	}
	waitAether(t, d, "switch failure", func(s warp.SessionStatus) bool {
		return !s.Busy && s.Phase == "error"
	})
	// Stored settings rolled back with the session: the tab, the
	// traffic, and the next connect all keep the previous config.
	if got := d.config().Aether; got.Route != warp.RouteWarpPsiphon || got.PsiphonRegion != "RO" {
		t.Fatalf("stored aether after failed switch: %+v", got)
	}
}

// A found scan endpoint auto-saves while disconnected and is refused
// while the core is on, keeping the previous endpoint.
func TestSaveScannedAetherSettings(t *testing.T) {
	dir := t.TempDir()
	d := &Daemon{paths: DataPaths{Dir: dir, Config: filepath.Join(dir, "config.json")}}
	d.cfg = config.Default()
	d.cfg.Aether = warp.DefaultAetherConfig()
	d.off = true
	next := warp.DefaultAetherConfig()
	next.Masque.Endpoint = "162.159.197.2:443"
	if err := d.saveScannedAetherSettings(next); err != nil {
		t.Fatal(err)
	}
	if d.config().Aether.Masque.Endpoint != "162.159.197.2:443" {
		t.Fatalf("saved endpoint: %+v", d.config().Aether.Masque)
	}
	loaded, _, err := config.Load(d.paths.Config)
	if err != nil || loaded.Aether.Masque.Endpoint != "162.159.197.2:443" {
		t.Fatalf("persisted endpoint: %+v %v", loaded.Aether.Masque, err)
	}
	d.off = false
	next.Masque.Endpoint = "162.159.196.1:443"
	if err := d.saveScannedAetherSettings(next); err == nil ||
		!strings.Contains(err.Error(), "aether_connected") {
		t.Fatalf("save while on: %v", err)
	}
	if d.config().Aether.Masque.Endpoint != "162.159.197.2:443" {
		t.Fatal("previous endpoint not kept")
	}
}

func TestSetAetherSettingsResetAllowedWhenEntitlementClosed(t *testing.T) {
	dir := t.TempDir()
	d := &Daemon{paths: DataPaths{Dir: dir, Config: filepath.Join(dir, "config.json")}, off: true}
	d.cfg = config.Default()
	d.cfg.Aether.PsiphonRegion = "DE"
	d.RequireEntitlement()
	d.setEntitlements(map[string]bool{}, 9999999999999)
	next := warp.DefaultAetherConfig()
	next.PsiphonRegion = "FR"
	if _, err := d.SetAetherSettings(next); err == nil || !strings.Contains(err.Error(), "entitlement_closed") {
		t.Fatalf("non-preset save while closed: %v", err)
	}
	if _, err := d.SetAetherSettings(warp.DefaultAetherConfig()); err != nil {
		t.Fatalf("preset reset while closed: %v", err)
	}
	if got := d.config().Aether; got.PsiphonRegion != "RO" {
		t.Fatalf("reset region %q", got.PsiphonRegion)
	}
}
