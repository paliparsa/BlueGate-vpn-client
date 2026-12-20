package service

import (
	"net/http"
	"testing"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/warp"
)

func TestAetherEntitlementArea(t *testing.T) {
	if got := entitlementArea(http.MethodPost, "/api/aether"); got != "connectCurrent+connectPsiphon" {
		t.Fatal(got)
	}
	d := &Daemon{}
	d.RequireEntitlement()
	d.setEntitlements(map[string]bool{"connectCurrent": true}, 9999999999999)
	if d.entitlementOpen("connectCurrent+connectPsiphon") {
		t.Fatal("psiphon open without connectPsiphon")
	}
	d.setEntitlements(map[string]bool{"connectCurrent": true, "connectPsiphon": true}, 9999999999999)
	if !d.entitlementOpen("connectCurrent+connectPsiphon") {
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
}
