package service

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

// The web dashboard of an app-hosted core starts locked and opens
// only for what the app reports: typing the address, refreshing, a
// deep link, an old session cookie, or the dashboard password never
// bypass the BlueGate sign-in (v1.57.0).
func TestEntitlementGate(t *testing.T) {
	d := newTestDaemon(t)
	d.localToken = "app-token"
	d.RequireEntitlement()
	srv := newDashboardServer(d)
	handler := srv.handler()
	call := func(method, path, host, token string, cookie *http.Cookie, body string) *httptest.ResponseRecorder {
		req := httptest.NewRequest(method, path, strings.NewReader(body))
		req.RemoteAddr = "127.0.0.1:1234"
		req.Host = host
		if method != http.MethodGet {
			req.Header.Set("Content-Type", "application/json")
		}
		if token != "" {
			req.Header.Set(localTokenHeader, token)
		}
		if cookie != nil {
			req.AddCookie(cookie)
		}
		rec := httptest.NewRecorder()
		handler.ServeHTTP(rec, req)
		return rec
	}
	browser := func(method, path string, cookie *http.Cookie) *httptest.ResponseRecorder {
		return call(method, path, "127.0.0.1:10820", "", cookie, "{}")
	}

	// Locked from the start, on every address form and deep link.
	for _, host := range []string{"127.0.0.1:10820", "localhost:10820", "[::1]:10820"} {
		if rec := call(http.MethodGet, "/api/status", host, "", nil, ""); rec.Code == http.StatusOK {
			t.Fatalf("locked dashboard answered status on %s", host)
		}
	}
	if rec := browser(http.MethodPost, "/api/power", nil); rec.Code == http.StatusOK {
		t.Fatal("locked dashboard turned the proxy on")
	}
	// The page itself loads (it shows the locked notice) and the
	// session answer says locked, unauthenticated.
	if rec := browser(http.MethodGet, "/app/", nil); rec.Code != http.StatusOK {
		t.Fatalf("dashboard page: %d", rec.Code)
	}
	rec := browser(http.MethodGet, "/api/session", nil)
	var info map[string]bool
	if json.Unmarshal(rec.Body.Bytes(), &info) != nil || !info["locked"] || info["authenticated"] {
		t.Fatalf("session info while locked: %s", rec.Body.String())
	}
	// The app itself is never gated, and only it may report.
	if rec := call(http.MethodGet, "/api/status", "127.0.0.1:10820", "app-token", nil, ""); rec.Code != http.StatusOK {
		t.Fatalf("app status while locked: %d", rec.Code)
	}
	report := `{"open":{"connectBlueGate":true},"valid_until":9999999999999}`
	if rec := call(http.MethodPost, "/api/entitlement", "127.0.0.1:10820", "", nil, report); rec.Code == http.StatusOK {
		t.Fatal("a browser reported entitlements")
	}

	// A dashboard password does not open the locked gate.
	cfg := d.config()
	cfg.Dashboard.Username = "admin"
	password := "a long password"
	if _, err := d.updateSettings(cfg, &password); err != nil {
		t.Fatal(err)
	}
	login := `{"username":"admin","password":"a long password"}`
	if rec := call(http.MethodPost, "/api/session", "127.0.0.1:10820", "", nil, login); rec.Code == http.StatusOK {
		t.Fatal("dashboard password opened the locked gate")
	}

	// The app reports a valid sign-in: connect opens, the rest stays
	// closed, and app-only calls stay app-only even with a session.
	if rec := call(http.MethodPost, "/api/entitlement", "127.0.0.1:10820", "app-token", nil, report); rec.Code != http.StatusOK {
		t.Fatalf("app report: %d %s", rec.Code, rec.Body.String())
	}
	if rec := call(http.MethodPost, "/api/session", "127.0.0.1:10820", "", nil, login); rec.Code != http.StatusOK {
		t.Fatalf("login after sign-in: %d", rec.Code)
	} else {
		var cookie *http.Cookie
		for _, c := range rec.Result().Cookies() {
			if c.Name == sessionCookieName {
				cookie = c
			}
		}
		if cookie == nil {
			t.Fatal("no session cookie")
		}
		if rec := browser(http.MethodGet, "/api/status", cookie); rec.Code != http.StatusOK {
			t.Fatalf("status with session: %d", rec.Code)
		}
		if rec := browser(http.MethodPost, "/api/signin", cookie); rec.Code != http.StatusForbidden {
			t.Fatalf("addAccount closed but sign-in answered %d", rec.Code)
		}
		if rec := browser(http.MethodGet, "/api/backup", cookie); rec.Code != http.StatusForbidden {
			t.Fatalf("backup closed but export answered %d", rec.Code)
		}
		if rec := browser(http.MethodPost, "/api/engine", cookie); rec.Code != http.StatusForbidden {
			t.Fatalf("engine is app-only but answered %d", rec.Code)
		}

		// Signing out in the app closes the gate again; the old
		// cookie does not keep it open.
		closed := `{"open":{},"valid_until":0}`
		call(http.MethodPost, "/api/entitlement", "127.0.0.1:10820", "app-token", nil, closed)
		if rec := browser(http.MethodGet, "/api/status", cookie); rec.Code == http.StatusOK {
			t.Fatal("old cookie kept the dashboard open after sign-out")
		}
	}

	// An expired validity window closes on its own.
	d.setEntitlements(map[string]bool{"connectBlueGate": true},
		time.Now().Add(-time.Second).UnixMilli())
	if !d.dashboardLocked() {
		t.Fatal("expired report still open")
	}
	// The consumer build is gated by default (security C3): a fresh
	// daemon is locked, off, and refuses power-on until the app
	// reports a valid entitlement. The server build is exempt.
	d2 := newRawTestDaemon(t)
	if StandaloneCore {
		if d2.dashboardLocked() || !d2.entitlementOpen("backup") {
			t.Fatal("server core gated")
		}
	} else {
		if !d2.dashboardLocked() || d2.entitlementOpen("backup") || !d2.isOff() {
			t.Fatal("consumer core not locked by default")
		}
		d2.SetOn(true)
		d2.Connect()
		d2.AutoConnect()
		if !d2.isOff() || d2.ConnectPending() || d2.autoConnecting() {
			t.Fatal("consumer core powered on without entitlement")
		}
		d2.setEntitlements(map[string]bool{"connectBlueGate": true},
			time.Now().Add(time.Hour).UnixMilli())
		d2.SetOn(true)
		if d2.isOff() {
			t.Fatal("consumer core stayed off with entitlement")
		}
		d2.setEntitlements(map[string]bool{}, 0)
		if !d2.isOff() {
			t.Fatal("closing entitlement did not stop the proxy")
		}
	}
}
