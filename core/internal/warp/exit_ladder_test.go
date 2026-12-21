package warp

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// 1.83: WARP country always automatic; old values inert.
func TestWarpCountryAlwaysAuto(t *testing.T) {
	cfg := DefaultAetherConfig()
	cfg.Common.ExitLoc = "DE"
	cfg.Gool.NAT64 = "NL,GB"
	n, err := cfg.Normalize()
	if err != nil {
		t.Fatal(err)
	}
	if n.Common.ExitLoc != "auto" || n.Gool.NAT64 != NAT64Auto {
		t.Fatalf("exitLoc=%q nat64=%q", n.Common.ExitLoc, n.Gool.NAT64)
	}
	launch, err := BuildLaunch(n, LaunchOptions{BindAddr: "127.0.0.1:9", PsiphonBind: "127.0.0.1:10",
		HelperPath: helperFile(t), ConfigPath: "cfg.json"})
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(strings.Join(launch.Args, " "), "--exit-loc") {
		t.Fatalf("launch carries exit-loc: %v", launch.Args)
	}
}

func helperFile(t *testing.T) string {
	t.Helper()
	p := filepath.Join(t.TempDir(), HelperName)
	if err := os.WriteFile(p, []byte("x"), 0o755); err != nil {
		t.Fatal(err)
	}
	return p
}

// Psiphon -> WARP: reverse flag, ephemeral internal bind, final exit
// is the main WARP bind, transport forced h2, region still sent.
func TestPsiphonWarpLaunch(t *testing.T) {
	for _, protocol := range []string{ProtocolMASQUE, ProtocolMim, ProtocolGool} {
		cfg := DefaultAetherConfig()
		cfg.Route = RoutePsiphonWarp
		cfg.Protocol = protocol
		cfg.PsiphonRegion = "DE"
		s := cfg.settingsFor(protocol)
		s.Transport = TransportH3
		cfg.setSettings(protocol, s)
		launch, err := BuildLaunch(cfg, LaunchOptions{BindAddr: "127.0.0.1:9",
			HelperPath: helperFile(t), ConfigPath: "cfg.json"})
		if err != nil {
			t.Fatalf("%s: %v", protocol, err)
		}
		args := strings.Join(launch.Args, " ")
		for _, want := range []string{"--psiphon-reverse", "--psiphon-bind 127.0.0.1:0", "--h2", "--psiphon-region DE"} {
			if !strings.Contains(args, want) {
				t.Fatalf("%s missing %q: %s", protocol, want, args)
			}
		}
		if strings.Contains(args, "--h3") || launch.ExitAddr != "127.0.0.1:9" {
			t.Fatalf("%s h3/exit: %s %s", protocol, args, launch.ExitAddr)
		}
		if !strings.Contains(strings.Join(launch.Env, " "), "AETHER_PSIPHON=reverse") {
			t.Fatalf("%s env %v", protocol, launch.Env)
		}
	}
	for _, protocol := range []string{ProtocolWG, ProtocolGoolClassic} {
		cfg := DefaultAetherConfig()
		cfg.Route = RoutePsiphonWarp
		cfg.Protocol = protocol
		if _, err := cfg.Normalize(); err == nil {
			t.Fatalf("%s reverse accepted", protocol)
		}
	}
}

// Scanner keeps the Psiphon carrier only in psiphon-warp.
func TestScanConfigReverseCarrier(t *testing.T) {
	cfg := DefaultAetherConfig()
	cfg.Route = RoutePsiphonWarp
	scan, err := scanConfig(cfg)
	if err != nil || scan.Route != RoutePsiphonWarp || scan.Masque.Endpoint != "" {
		t.Fatalf("reverse scan %+v %v", scan, err)
	}
	cfg.Route = RouteWarpPsiphon
	scan, err = scanConfig(cfg)
	if err != nil || scan.Route != RouteWarp {
		t.Fatalf("chain scan %+v %v", scan, err)
	}
}

// v1 psiphon-first migrates to psiphon-warp; exitLoc ignored.
func TestMigratePsiphonFirst(t *testing.T) {
	cfg, err := ParseAetherConfig([]byte(`{"schemaVersion":1,"protocol":"masque","placement":"psiphon-first","exitLoc":"DE"}`))
	if err != nil {
		t.Fatal(err)
	}
	if cfg.Route != RoutePsiphonWarp || cfg.Common.ExitLoc != "auto" {
		t.Fatalf("migrated %+v", cfg)
	}
}
