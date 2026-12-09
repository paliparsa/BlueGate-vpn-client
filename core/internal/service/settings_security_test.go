package service

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/guardian"
)

// C6: the settings API must not hand secrets to a browser session, and a
// browser save must not replace the whole config or move the Mozilla
// token destination.
func TestSettingsBrowserViewAndMerge(t *testing.T) {
	d := newTestDaemon(t)
	d.localToken = "app-token"
	cfg := d.config()
	cfg.Proxy.Username = "socks-user"
	cfg.Proxy.Password = "socks-secret"
	cfg.Network.APIRelay = "https://relay.example/?secret=relay-secret"
	cfg.Network.UpstreamProxy = "127.0.0.1:7890"
	cfg.Network.UpstreamProxyUsername = "up-user"
	cfg.Network.UpstreamProxyPassword = "up-secret"
	cfg.Engine.Mode = config.EngineXray
	cfg.Engine.XrayLink = testXrayLink
	cfg.Engine.PolicyLinks = []string{testXrayLink}
	cfg.Engine.ChainLinks = []string{testXrayLink}
	cfg.SystemProxy.Mode = config.SystemProxyTun
	cfg.Tun.Programs = []config.TunProgram{{Name: "steam.exe", Path: "/games/steam.exe"}}
	if _, err := d.updateSettings(cfg, nil); err != nil {
		t.Fatal(err)
	}
	s := &dashboardServer{d: d}

	// Browser view: no secret values anywhere in the body.
	rec := httptest.NewRecorder()
	s.handleSettingsGet(rec, httptest.NewRequest(http.MethodGet, "/api/settings", nil))
	body := rec.Body.String()
	for _, secret := range []string{"socks-secret", "relay-secret", "up-secret", "cGFzc3dvcmQ", "/games/steam.exe"} {
		if strings.Contains(body, secret) {
			t.Fatalf("browser settings leaked %q: %s", secret, body)
		}
	}
	if !strings.Contains(body, secretSetMarker) {
		t.Fatal("browser settings did not mark saved secrets")
	}

	// App (local token) view: edits proxy/upstream/relay, but engine
	// credentials are still never read back.
	req := httptest.NewRequest(http.MethodGet, "/api/settings", nil)
	req.RemoteAddr = "127.0.0.1:1234"
	req.Header.Set(localTokenHeader, "app-token")
	rec = httptest.NewRecorder()
	s.handleSettingsGet(rec, req)
	body = rec.Body.String()
	if !strings.Contains(body, "socks-secret") || strings.Contains(body, "cGFzc3dvcmQ") {
		t.Fatalf("app settings view wrong: %s", body)
	}

	// A hostile browser save tries to replace everything sensitive.
	attack := d.config()
	attack.Engine.Mode = config.EngineMozilla
	attack.Engine.XrayLink = "ss://evil"
	attack.Engine.PolicyLinks = []string{"ss://evil"}
	attack.Engine.ChainLinks = []string{"ss://evil"}
	attack.SystemProxy.Mode = config.SystemProxyClear
	attack.Tun.Programs = []config.TunProgram{{Name: "evil.exe", Path: "/evil.exe"}}
	attack.Network.GuardianEndpoint = "https://evil.example"
	attack.Network.Edge = "203.0.113.9"
	attack.Dashboard.Listen = "0.0.0.0:9999"
	attack.Dashboard.Username = "attacker"
	attack.Proxy.Password = secretSetMarker
	attack.Network.APIRelay = secretSetMarker
	attack.Network.UpstreamProxyPassword = secretSetMarker
	attack.Proxy.Transport = "h3" // an allowed panel field
	payload, _ := json.Marshal(map[string]any{
		"config":             attack,
		"dashboard_password": "attacker-password",
	})
	d.RequireEntitlement() // consumer app core
	req = httptest.NewRequest(http.MethodPut, "/api/settings", strings.NewReader(string(payload)))
	req.Header.Set("Content-Type", "application/json")
	rec = httptest.NewRecorder()
	s.handleSettingsPut(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("browser save: %d %s", rec.Code, rec.Body.String())
	}
	got := d.config()
	if got.Engine.XrayLink != testXrayLink || len(got.Engine.PolicyLinks) != 1 || got.Engine.PolicyLinks[0] != testXrayLink ||
		len(got.Engine.ChainLinks) != 1 || got.Engine.ChainLinks[0] != testXrayLink {
		t.Fatal("browser save replaced engine credentials")
	}
	if got.SystemProxy.Mode != config.SystemProxyTun || len(got.Tun.Programs) != 1 || got.Tun.Programs[0].Path != "/games/steam.exe" {
		t.Fatal("browser save replaced system-proxy/TUN settings")
	}
	if got.Network.GuardianEndpoint != guardian.DefaultEndpoint {
		t.Fatalf("Guardian endpoint moved to %q", got.Network.GuardianEndpoint)
	}
	if got.Dashboard.Listen == "0.0.0.0:9999" || got.Dashboard.Username == "attacker" || got.Dashboard.PasswordHash != "" {
		t.Fatal("browser save changed the dashboard login/listen in the consumer core")
	}
	if got.Proxy.Password != "socks-secret" || got.Network.UpstreamProxyPassword != "up-secret" ||
		!strings.Contains(got.Network.APIRelay, "relay-secret") {
		t.Fatal("secret marker did not keep the saved secrets")
	}
	if got.Proxy.Transport != "h3" {
		t.Fatal("allowed panel field was not saved")
	}
}

// Reading settings needs the routing/DNS/core entitlement, not just any
// open area.
func TestSettingsReadNeedsRoutingEntitlement(t *testing.T) {
	if area := entitlementArea(http.MethodGet, "/api/settings"); area != "routingDnsCore" {
		t.Fatalf("GET /api/settings area = %q", area)
	}
}

// A tampered Guardian endpoint in config.json is reset on load, and
// validation refuses any other destination for the Mozilla token.
func TestGuardianEndpointFixed(t *testing.T) {
	cfg := config.Default()
	cfg.Network.GuardianEndpoint = "https://evil.example"
	if err := cfg.Validate(); err == nil {
		t.Fatal("custom Guardian endpoint validated")
	}
}
