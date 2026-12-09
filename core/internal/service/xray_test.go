package service

import (
	"encoding/json"
	"net"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
)

const testXrayLink = "ss://YWVzLTI1Ni1nY206cGFzc3dvcmQ@127.0.0.1:1#Test%20Profile"

func TestSetEngineValidatesAndStoresLinkPrivately(t *testing.T) {
	d := newTestDaemon(t)
	if _, err := d.SetEngine("bogus", "", EngineOptions{}); err == nil {
		t.Fatal("bogus mode accepted")
	}
	if _, err := d.SetEngine(config.EngineXray, "", EngineOptions{}); err == nil {
		t.Fatal("xray without a profile accepted")
	}
	if _, err := d.SetEngine(config.EngineXray, "not a link", EngineOptions{}); err == nil {
		t.Fatal("invalid link accepted")
	}
	view, err := d.SetEngine(config.EngineXray, testXrayLink, EngineOptions{})
	if err != nil {
		t.Fatal(err)
	}
	if view.Mode != config.EngineXray {
		t.Fatalf("mode = %q", view.Mode)
	}
	// Saved in the private config, never returned by the settings API.
	cfg, _, err := config.Load(d.paths.Config)
	if err != nil {
		t.Fatal(err)
	}
	if cfg.Engine.XrayLink != testXrayLink {
		t.Fatal("link not stored")
	}
	s := &dashboardServer{d: d}
	rec := httptest.NewRecorder()
	s.handleSettingsGet(rec, httptest.NewRequest(http.MethodGet, "/api/settings", nil))
	if strings.Contains(rec.Body.String(), "cGFzc3dvcmQ") || strings.Contains(rec.Body.String(), testXrayLink) {
		t.Fatal("settings API leaked the profile link")
	}
	// A settings save with the masked (empty) link keeps the stored one.
	next := d.config()
	next.Engine.XrayLink = ""
	if _, err := d.updateSettings(next, nil); err != nil {
		t.Fatal(err)
	}
	if d.config().Engine.XrayLink != testXrayLink {
		t.Fatal("settings save dropped the stored link")
	}
	// Back to Mozilla, then clearing the link.
	if _, err := d.SetEngine(config.EngineMozilla, "-", EngineOptions{}); err != nil {
		t.Fatal(err)
	}
	if d.config().Engine.XrayLink != "" {
		t.Fatal("link not cleared")
	}
}

func TestStartXrayEngineNeedsNoAccount(t *testing.T) {
	d := newTestDaemon(t)
	if _, err := d.SetEngine(config.EngineXray, testXrayLink, EngineOptions{}); err != nil {
		t.Fatal(err)
	}
	engine, err := d.startEngine()
	if err != nil {
		t.Fatal(err)
	}
	defer engine.stop()
	if engine.xray == nil || !engine.xray.Running() {
		t.Fatal("xray engine not running")
	}
	d.mu.Lock()
	d.engine = engine
	view := d.xrayViewLocked(engine)
	d.mu.Unlock()
	if !view.Running || view.Profile != "Test Profile" || view.Protocol != "ss" {
		t.Fatalf("view = %+v", view)
	}
	// The profile's server refuses: no data crosses, never direct. (Xray
	// answers the socks request before dialing, so the failure shows on
	// the first read.)
	conn, err := engine.routed.OpenTunnel("example.com:443")
	if err != nil {
		t.Fatal(err)
	}
	_ = conn.SetDeadline(time.Now().Add(5 * time.Second))
	if _, err := conn.Write([]byte("GET / HTTP/1.0\r\n\r\n")); err == nil {
		buf := make([]byte, 64)
		if n, err := conn.Read(buf); err == nil && n > 0 {
			t.Fatal("data crossed a dead profile")
		}
	}
	_ = conn.Close()
	// UDP associate with the xray socks inbound works.
	tunnel, err := engine.routed.OpenUDP("8.8.8.8:53", "")
	if err != nil {
		t.Fatal(err)
	}
	_ = tunnel.Close()
	// Status JSON carries the engine section without the link.
	status, err := d.StatusView()
	if err != nil {
		t.Fatal(err)
	}
	data, _ := json.Marshal(status)
	if !strings.Contains(string(data), `"engine"`) || strings.Contains(string(data), "cGFzc3dvcmQ") {
		t.Fatalf("status engine section wrong: %s", data)
	}
}

func TestXrayDelayRejectsBadLink(t *testing.T) {
	d := newTestDaemon(t)
	if _, err := d.XrayDelay(""); err == nil {
		t.Fatal("delay without a profile accepted")
	}
	if _, err := d.XrayDelay("vless://broken"); err == nil {
		t.Fatal("delay with a broken link accepted")
	}
}

func TestSetEngineStoresXraySettings(t *testing.T) {
	d := newTestDaemon(t)
	routing, dns, sniffing, mux := config.RoutingBypassCNIR, "9.9.9.9", false, true
	view, err := d.SetEngine(config.EngineXray, testXrayLink, EngineOptions{
		Routing: &routing, RemoteDNS: &dns, Sniffing: &sniffing, Mux: &mux,
	})
	if err != nil {
		t.Fatal(err)
	}
	if view.Routing != routing || view.RemoteDNS != dns || view.Sniffing || !view.Mux {
		t.Fatalf("view settings = %+v", view)
	}
	cfg, _, err := config.Load(d.paths.Config)
	if err != nil {
		t.Fatal(err)
	}
	if cfg.Engine.Routing != routing || cfg.Engine.RemoteDNS != dns ||
		!cfg.Engine.NoSniffing || !cfg.Engine.Mux {
		t.Fatalf("stored settings = %+v", cfg.Engine)
	}
	// Absent fields keep the stored values; bad ones are refused.
	if _, err := d.SetEngine(config.EngineXray, "", EngineOptions{}); err != nil {
		t.Fatal(err)
	}
	if d.config().Engine.Routing != routing {
		t.Fatal("settings reset by an options-less call")
	}
	badRouting, badDNS := "sideways", "not a host!"
	if _, err := d.SetEngine(config.EngineXray, "", EngineOptions{Routing: &badRouting}); err == nil {
		t.Fatal("bogus routing accepted")
	}
	if _, err := d.SetEngine(config.EngineXray, "", EngineOptions{RemoteDNS: &badDNS}); err == nil {
		t.Fatal("bogus DNS accepted")
	}
	// The engine starts with the settings in force.
	engine, err := d.startEngine()
	if err != nil {
		t.Fatal(err)
	}
	defer engine.stop()
	if engine.xray == nil || !engine.xray.Running() {
		t.Fatal("xray engine not running with settings")
	}
}

// Switching between two license configs while connected must stop the
// old engine and run the newly selected profile, not the previous one.
func TestSwitchingXrayProfileStopsOldEngine(t *testing.T) {
	d, _ := runLazyDaemon(t)
	const linkB = "ss://YWVzLTI1Ni1nY206cGFzc3dvcmQ@127.0.0.1:2#Second%20Profile"
	if _, err := d.SetEngine(config.EngineXray, testXrayLink, EngineOptions{}); err != nil {
		t.Fatal(err)
	}
	var first *proxyEngine
	waitForCondition(t, 5*time.Second, func() bool {
		first = d.currentEngine()
		return first != nil && first.xrayProfile != nil && first.xrayProfile.Name == "Test Profile"
	})
	if _, err := d.SetEngine(config.EngineXray, linkB, EngineOptions{}); err != nil {
		t.Fatal(err)
	}
	waitForCondition(t, 5*time.Second, func() bool {
		e := d.currentEngine()
		return e != nil && e != first && e.xrayProfile != nil &&
			e.xrayProfile.Name == "Second Profile" && e.xray.Running()
	})
	if first.xray.Running() {
		t.Fatal("previous profile engine still running after switch")
	}
	if d.config().Engine.XrayLink != linkB {
		t.Fatal("core does not hold the newly selected link")
	}
}

// Desired vs applied identity: a switch bumps the generation and the
// status proves the new profile is the applied one; resending the
// stored config while a different engine runs restarts onto it.
func TestEngineIdentityGeneration(t *testing.T) {
	d, _ := runLazyDaemon(t)
	const linkB = "ss://YWVzLTI1Ni1nY206cGFzc3dvcmQ@127.0.0.1:2#Second%20Profile"
	viewA, err := d.SetEngine(config.EngineXray, testXrayLink, EngineOptions{})
	if err != nil {
		t.Fatal(err)
	}
	if viewA.DesiredIdentity == "" || viewA.DesiredGeneration == 0 {
		t.Fatalf("desired pair missing: %+v", viewA)
	}
	waitForCondition(t, 5*time.Second, func() bool {
		status, err := d.StatusView()
		return err == nil && status.Engine.AppliedIdentity == viewA.DesiredIdentity &&
			status.Engine.AppliedGeneration >= viewA.DesiredGeneration &&
			status.Engine.Running && !status.Engine.StartedAt.IsZero()
	})
	viewB, err := d.SetEngine(config.EngineXray, linkB, EngineOptions{})
	if err != nil {
		t.Fatal(err)
	}
	if viewB.DesiredIdentity == viewA.DesiredIdentity ||
		viewB.DesiredGeneration <= viewA.DesiredGeneration {
		t.Fatalf("switch did not bump identity/generation: A=%+v B=%+v", viewA, viewB)
	}
	// The answer still names the old applied engine until restart lands.
	if viewB.AppliedIdentity != viewA.DesiredIdentity {
		t.Fatalf("applied identity should lag desired: %+v", viewB)
	}
	waitForCondition(t, 5*time.Second, func() bool {
		status, err := d.StatusView()
		return err == nil && status.Engine.AppliedIdentity == viewB.DesiredIdentity &&
			status.Engine.Profile == "Second Profile"
	})
	// Resend the stored config after pretending another engine runs:
	// it must restart and re-apply, not no-op on "unchanged".
	engine := d.currentEngine()
	engine.identity = "stale"
	viewC, err := d.SetEngine(config.EngineXray, linkB, EngineOptions{})
	if err != nil {
		t.Fatal(err)
	}
	if viewC.DesiredGeneration <= viewB.DesiredGeneration {
		t.Fatalf("resend with mismatched engine did not bump: %+v", viewC)
	}
	waitForCondition(t, 5*time.Second, func() bool {
		e := d.currentEngine()
		return e != nil && e != engine && e.identity == viewC.DesiredIdentity
	})
	// Identity is a hash: no link or password in it, and sealed copies
	// do not change it.
	cfg := d.config().Engine
	sealed := cfg
	sealed.XrayLinkEncrypted = "sealed-copy"
	if engineIdentity(cfg) != engineIdentity(sealed) {
		t.Fatal("sealed copy changed identity")
	}
	if strings.Contains(viewC.DesiredIdentity, "cGFzc3dvcmQ") {
		t.Fatal("identity leaks the profile link")
	}
}

// An unspecified relay address is replaced by the control connection's
// peer; a real one is left alone.
func TestNormalizeRelay(t *testing.T) {
	remote := &net.TCPAddr{IP: net.ParseIP("127.0.0.1"), Port: 10808}
	for in, want := range map[string]string{
		"0.0.0.0:5000":       "127.0.0.1:5000",
		"[::]:5000":          "127.0.0.1:5000",
		"10.0.0.2:5000":      "10.0.0.2:5000",
		"relay.example:5000": "relay.example:5000",
	} {
		if got := normalizeRelay(in, remote); got != want {
			t.Errorf("%s: %q, want %q", in, got, want)
		}
	}
}

// Rapid A-B-A switches settle on the last selection; earlier engines
// are stopped, so their connections cannot stay on an old exit.
func TestRapidSwitchSettlesOnLast(t *testing.T) {
	d, _ := runLazyDaemon(t)
	const linkB = "ss://YWVzLTI1Ni1nY206cGFzc3dvcmQ@127.0.0.1:2#Second%20Profile"
	var last XrayView
	var engines []*proxyEngine
	for _, link := range []string{testXrayLink, linkB, testXrayLink, linkB} {
		view, err := d.SetEngine(config.EngineXray, link, EngineOptions{})
		if err != nil {
			t.Fatal(err)
		}
		last = view
		if e := d.currentEngine(); e != nil {
			engines = append(engines, e)
		}
	}
	waitForCondition(t, 10*time.Second, func() bool {
		status, err := d.StatusView()
		return err == nil && status.Engine.AppliedIdentity == last.DesiredIdentity &&
			status.Engine.Profile == "Second Profile" && status.Engine.Running
	})
	current := d.currentEngine()
	for _, e := range engines {
		if e != current && e.xray != nil && e.xray.Running() {
			t.Fatal("an earlier engine still runs after rapid switches")
		}
	}
}
