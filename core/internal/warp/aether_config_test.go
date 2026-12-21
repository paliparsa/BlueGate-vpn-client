package warp

import (
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestDefaultConfigValid(t *testing.T) {
	cfg := DefaultAetherConfig()
	if err := cfg.Validate(); err != nil {
		t.Fatal(err)
	}
	if cfg.Route != RouteWarpPsiphon || cfg.Protocol != ProtocolMASQUE || cfg.Masque.Transport != TransportH2 ||
		cfg.Masque.Endpoint != "162.159.198.60:500" || cfg.Common.Scan != ScanBalanced ||
		cfg.Common.IPVersion != IPVersionIPv4 || cfg.Psiphon.Connection != PsiphonDirect ||
		len(cfg.Psiphon.CDNSets) != 1 || cfg.Psiphon.CDNSets[0] != "cloudflare" || cfg.PsiphonRegion != "RO" {
		t.Fatalf("hidden default preset: %+v", cfg)
	}
	if DefaultPresetName != "FASTEST! (Psiphon)" {
		t.Fatal(DefaultPresetName)
	}
}

func TestParseV2AndLockedFields(t *testing.T) {
	cfg, err := ParseAetherConfig([]byte(`{"schemaVersion":2,"route":"warp-psiphon","protocol":"gool","psiphonRegion":"de","psiphon":{"connection":"cdn","cdnSets":["cloudflare"],"readyTimeoutSeconds":120}}`))
	if err != nil {
		t.Fatal(err)
	}
	if cfg.PsiphonRegion != "DE" || cfg.Gool.Transport != TransportH2 {
		t.Fatalf("parsed: %+v", cfg)
	}
	for _, bad := range []string{
		`{"schemaVersion":2,"sponsorId":"x"}`,
		`{"schemaVersion":2,"route":"psiphon-first"}`,
		`{"schemaVersion":2,"psiphonRegion":"europe"}`,
		`{"schemaVersion":2,"protocol":"wg","wg":{"transport":"h2"}}`,
		`{"schemaVersion":2,"protocol":"masque","masque":{"transport":"h3","fragment":true}}`,
		`{"schemaVersion":2,"protocol":"gool-classic","goolClassic":{"outerEndpoint":"1.2.3.4:2408","innerEndpoint":"1.2.3.4:2408"}}`,
		`{"schemaVersion":2,"common":{"dns":["dns.example"]}}`,
		`{"schemaVersion":2,"route":null}`,
		`{"schemaVersion":2,"common":{"dns":"1.1.1.1"}}`,
		`{"schemaVersion":2,"psiphon":{"cdnSets":"cloudflare"}}`,
		`{"schemaVersion":2,"common":{"dns":[null]}}`,
	} {
		if _, err := ParseAetherConfig([]byte(bad)); err == nil {
			t.Errorf("accepted %s", bad)
		}
	}
}

func TestAetherSettingsNullSlicesRoundTrip(t *testing.T) {
	// Zero/redacted settings must serialize empty slices as [], not null.
	data, err := json.Marshal(AetherConfig{})
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(data), `"dns":null`) || strings.Contains(string(data), `"cdnSets":null`) {
		t.Fatalf("zero settings serialize null slices: %s", data)
	}
	if !strings.Contains(string(data), `"dns":[]`) || !strings.Contains(string(data), `"cdnSets":[]`) {
		t.Fatalf("zero settings missing empty slices: %s", data)
	}
	// Older stored/dashboard JSON with null dns/cdnSets normalizes to [].
	cfg, err := ParseAetherConfig([]byte(`{"schemaVersion":2,"common":{"dns":null},"psiphon":{"cdnSets":null}}`))
	if err != nil {
		t.Fatal(err)
	}
	if cfg.Common.DNS == nil || len(cfg.Common.DNS) != 0 || cfg.Psiphon.CDNSets == nil || len(cfg.Psiphon.CDNSets) != 0 {
		t.Fatalf("null slices not normalized: %+v", cfg)
	}
	zero, err := ParseAetherConfig([]byte(`{"schemaVersion":0,"common":{"dns":null},"psiphon":{"cdnSets":null}}`))
	if err != nil || zero.Masque.Endpoint != "" || zero.SchemaVersion != 2 {
		t.Fatalf("redacted zero config: %+v %v", zero, err)
	}
	if _, err := ParseAetherConfig([]byte(`{"schemaVersion":0,"route":"warp"}`)); err == nil {
		t.Fatal("partial schemaVersion 0 accepted")
	}
	data, err = json.Marshal(cfg)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := ParseAetherConfig(data); err != nil {
		t.Fatalf("round-trip: %v (%s)", err, data)
	}
}

func TestMigrateV1(t *testing.T) {
	cfg, err := ParseAetherConfig([]byte(`{"schemaVersion":1,"protocol":"mim","transport":"h3","placement":"warp-first","region":"europe","mode":"cdn","scan":"balanced","obfuscation":{"profile":"gfw"},"ipVersion":"both","exitLoc":"DE","advanced":{"psiphonTimeoutSeconds":90}}`))
	if err != nil {
		t.Fatal(err)
	}
	if cfg.Route != RouteWarpPsiphon || cfg.Mim.Transport != TransportH3 || cfg.PsiphonRegion != "auto" || cfg.Psiphon.ReadyTimeoutSeconds != 90 {
		t.Fatalf("migrated: %+v", cfg)
	}
	rev, err := ParseAetherConfig([]byte(`{"schemaVersion":1,"placement":"psiphon-first"}`))
	if err != nil || rev.Route != RoutePsiphonWarp {
		t.Fatalf("psiphon-first migrated: %+v %v", rev, err)
	}
}

func TestResetKeepsRoute(t *testing.T) {
	cfg := DefaultAetherConfig()
	cfg.Route, cfg.Masque.SNI = RoutePsiphon, "www.cloudflare.com"
	cfg.ResetProtocol(ProtocolMASQUE)
	if cfg.Masque.SNI != "auto" {
		t.Fatal(cfg.Masque)
	}
	cfg.Common.Scan = ScanIronclad
	cfg.ResetAll()
	if cfg.Route != RoutePsiphon || cfg.Common.Scan != ScanBalanced {
		t.Fatal(cfg)
	}
}

func TestCapabilityContract(t *testing.T) {
	data, err := json.Marshal(RequiredCapability())
	if err != nil {
		t.Fatal(err)
	}
	if _, err := ParseCapability(data); err != nil {
		t.Fatal(err)
	}
	bad := strings.Replace(string(data), `"bakedIdentity":false`, `"bakedIdentity":true`, 1)
	if _, err := ParseCapability([]byte(bad)); err == nil {
		t.Fatal("baked identity accepted")
	}
}

func TestLaunchRoutes(t *testing.T) {
	cfg := DefaultAetherConfig()
	cfg.Route = RouteWarp
	l, err := BuildLaunch(cfg, LaunchOptions{BindAddr: "127.0.0.1:1"})
	if err != nil || l.ExitAddr != "127.0.0.1:1" || !strings.Contains(strings.Join(l.Args, " "), "--masque --h2") {
		t.Fatalf("%+v %v", l, err)
	}
	cfg.Route = RoutePsiphon
	dir := t.TempDir()
	helper := filepath.Join(dir, "helper")
	_ = os.WriteFile(helper, []byte("x"), 0o755)
	if _, err := BuildLaunch(cfg, LaunchOptions{BindAddr: "127.0.0.1:1", HelperPath: helper}); err == nil ||
		!strings.Contains(err.Error(), "authorized_config_missing") {
		t.Fatalf("want authorized_config_missing, got %v", err)
	}
	cfg.Route = RouteWarpPsiphon
	cfg.PsiphonRegion = "DE"
	l, err = BuildLaunch(cfg, LaunchOptions{BindAddr: "127.0.0.1:1", PsiphonBind: "127.0.0.1:2",
		HelperPath: helper, ConfigPath: filepath.Join(dir, "c.json")})
	if err != nil || l.ExitAddr != "127.0.0.1:2" {
		t.Fatalf("%+v %v", l, err)
	}
	joined := strings.Join(l.Args, " ")
	for _, want := range []string{"--psiphon", "--psiphon-bind 127.0.0.1:2", "--psiphon-region DE", "--psiphon-bin"} {
		if !strings.Contains(joined, want) {
			t.Errorf("args missing %q: %s", want, joined)
		}
	}
}

func TestSanitizeAuthorized(t *testing.T) {
	raw := []byte(`{"PropagationChannelId":"A","SponsorId":"B","RemoteServerListURLs":["https://x"],"RemoteServerListSignaturePublicKey":"K","LimitTunnelProtocols":["SSH"],"DisableTactics":true,"ListenInterface":"eth0","UpstreamProxyURL":"socks5://evil"}`)
	clean, err := SanitizeAuthorizedConfig(raw, SourceDedicated)
	if err != nil {
		t.Fatal(err)
	}
	for _, banned := range []string{"LimitTunnelProtocols", "DisableTactics", "ListenInterface", "UpstreamProxyURL"} {
		if strings.Contains(string(clean), banned) {
			t.Errorf("kept %s", banned)
		}
	}
	if _, err := SanitizeAuthorizedConfig([]byte(`{"SponsorId":"placeholder"}`), SourceDedicated); err == nil {
		t.Fatal("placeholder accepted")
	}
	// Public bootstrap: exact pinned values accepted only as public;
	// the same raw as dedicated (user-supplied placeholder) is rejected,
	// and a fake claiming to be public is rejected.
	pub := PublicBootstrapConfig()
	if _, err := SanitizeAuthorizedConfig(pub.Raw, SourcePublicBootstrap); err != nil {
		t.Fatal(err)
	}
	if _, err := SanitizeAuthorizedConfig(pub.Raw, SourceDedicated); err == nil {
		t.Fatal("public placeholder accepted as dedicated")
	}
	if _, err := SanitizeAuthorizedConfig(raw, SourcePublicBootstrap); err == nil {
		t.Fatal("non-public config accepted as public bootstrap")
	}
	// Dedicated provider missing -> public fallback; broken -> fail.
	ac, err := resolveConfig(func() (AuthorizedConfig, error) { return AuthorizedConfig{}, ErrAuthorizedConfigMissing })
	if err != nil || ac.Source != SourcePublicBootstrap {
		t.Fatalf("fallback: %+v %v", ac.Source, err)
	}
	if _, err := resolveConfig(func() (AuthorizedConfig, error) {
		return AuthorizedConfig{}, &Error{Code: "dedicated_broken", Msg: "broken"}
	}); err == nil {
		t.Fatal("broken dedicated provider silently downgraded")
	}
}

func TestUDPAllowed(t *testing.T) {
	if !UDPAllowed(AetherConfig{Route: RouteWarp}, 443) {
		t.Fatal("warp udp")
	}
	if UDPAllowed(AetherConfig{Route: RoutePsiphon}, 443) || !UDPAllowed(AetherConfig{Route: RoutePsiphon}, 53) {
		t.Fatal("psiphon udp")
	}
}
