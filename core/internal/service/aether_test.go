package service

import (
	"context"
	"net/http"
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
	// Browser settings view never carries Aether pencil settings.
	view := settingsForClient(cfg, false)
	if view.Aether.Masque.Endpoint != "" || view.Aether.Route != "" {
		t.Fatalf("browser settings leaked aether: %+v", view.Aether)
	}
}
