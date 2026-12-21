package service

import (
	"net/http"
	"strings"
	"time"
)

// The web dashboard's BlueGate entitlement gate (v1.57.0). The desktop
// app hosts this core and holds the license; the dashboard must not be
// a way around the app's sign-in. When the gate is required (the app's
// core, RequireEntitlement) it starts locked — before the app has said
// anything, whatever address, path, or old session cookie the browser
// presents — and the app reports the resolved entitlements over the
// local token (POST /api/entitlement). A browser session cookie or a
// dashboard password never opens a locked gate; signing out, expiry,
// or an admin closing an area closes it again on the next report, and
// the reported validity window closes it on its own. Standalone cores
// (tray, console, headless server) do not require the gate: their
// dashboard keeps its own login.

// entitlementState is what the app last reported.
type entitlementState struct {
	open       map[string]bool
	validUntil int64 // milliseconds since epoch; 0 = already closed
}

// RequireEntitlement locks the dashboard API behind the app's reported
// entitlements. Call it before Run.
func (d *Daemon) RequireEntitlement() {
	d.entitlementGate.Store(true)
	// A browser must also hold a session the app issued (sign-in link)
	// or the dashboard login: typing the address alone opens nothing.
	d.RequireLocalToken()
}

// setEntitlements records the app's report.
func (d *Daemon) setEntitlements(open map[string]bool, validUntil int64) {
	d.entitlement.Store(&entitlementState{open: open, validUntil: validUntil})
	// Core-side expiry: even if the app dies, traffic stops at
	// validUntil instead of waiting for a new report.
	d.entitlementMu.Lock()
	if d.entitlementTimer != nil {
		d.entitlementTimer.Stop()
		d.entitlementTimer = nil
	}
	if d.entitlementGate.Load() && validUntil > 0 {
		wait := time.Until(time.UnixMilli(validUntil))
		if wait < 0 {
			wait = 0
		}
		d.entitlementTimer = time.AfterFunc(wait, func() {
			// Expiry cancels a probing Aether switch too, not only
			// a connected session.
			d.aetherSetEntitled(false)
			if !d.entitlementOpen("connectCurrent") && !d.isOff() {
				d.setOn(false)
			}
		})
	}
	d.entitlementMu.Unlock()
	if d.entitlementGate.Load() && !d.entitlementOpen("connectCurrent") && !d.isOff() {
		// License deleted/revoked/expired: stop carrying traffic.
		d.setOn(false)
	}
	if d.entitlementGate.Load() {
		d.aetherSetEntitled(d.entitlementOpen("connectCurrent") && d.entitlementOpen("connectPsiphon"))
	}
}

// entitlementOpen reports whether area is open right now. Without the
// gate everything is open (server build); with it, only what the
// app reported, inside its validity window.
func (d *Daemon) entitlementOpen(area string) bool {
	if !d.entitlementGate.Load() {
		return true
	}
	st := d.entitlement.Load()
	if st == nil || st.validUntil <= time.Now().UnixMilli() {
		return false
	}
	if area == "" { // any access at all (read-only status pages)
		for _, v := range st.open {
			if v {
				return true
			}
		}
		return false
	}
	if strings.Contains(area, "+") {
		for _, part := range strings.Split(area, "+") {
			if !d.entitlementOpen(part) {
				return false
			}
		}
		return true
	}
	if area == "connectAny" {
		return st.open["addAccount"] || st.open["connectBlueGate"] || st.open["connectPersonal"]
	}
	if area == "connect" {
		return st.open["connectBlueGate"] || st.open["connectPersonal"]
	}
	if area == "connectCurrent" {
		// The app reports whether the currently selected engine/profile
		// may connect (Mozilla vs license vs personal, WireGuard, group).
		// Older reports without it fall back to any connect area.
		if v, ok := st.open["connectCurrent"]; ok {
			return v
		}
		return st.open["connectBlueGate"] || st.open["connectPersonal"] || st.open["addAccount"]
	}
	return st.open[area]
}

// dashboardLocked reports whether the gate is required and nothing is
// open: the browser sees the locked page, not the dashboard.
func (d *Daemon) dashboardLocked() bool {
	return d.entitlementGate.Load() && !d.entitlementOpen("")
}

// entitlementArea maps a dashboard API call to the entitlement it
// needs, "local" for calls only the app itself (local token) may make,
// and "" for read-only calls any open area allows. The web panel uses
// none of the local-only calls; they exist for the app, and a browser
// session reaching them would bypass the app's gates (setting an
// arbitrary engine link, the system proxy, exiting the app).
func entitlementArea(method, path string) string {
	switch {
	case path == "/api/engine", path == "/api/engine/delay",
		path == "/api/system-proxy", path == "/api/system-proxy/applied",
		path == "/api/delay", path == "/api/tun/programs",
		path == "/api/app/exit", path == "/api/open-folder",
		path == "/api/dashboard/set-login", path == "/api/session/link",
		path == "/api/entitlement":
		return "local"
	case path == "/api/backup/import":
		return "backup+addAccount"
	case path == "/api/backup" || strings.HasPrefix(path, "/api/backup/"):
		return "backup"
	case strings.HasPrefix(path, "/api/signin"):
		return "addAccount"
	case path == "/api/accounts" && method == http.MethodGet,
		path == "/api/usage":
		return "addAccount"
	case strings.HasPrefix(path, "/api/accounts/") && method != http.MethodGet:
		// Remove/disable are always allowed in the guard; every other
		// account operation needs addAccount.
		return "addAccount"
	case path == "/api/settings",
		path == "/api/settings/reset", path == "/api/routing/update",
		path == "/api/routing/test", path == "/api/dns/test",
		path == "/api/relay/test", path == "/api/upstream-proxy/test":
		return "routingDnsCore"
	case path == "/api/routing" && method == http.MethodGet,
		path == "/api/logs", path == "/api/logs/stream",
		path == "/api/connections":
		return "routingDnsCore"
	case path == "/api/locations", path == "/api/edges",
		path == "/api/warp":
		return "addAccount"
	case path == "/api/status":
		return "connectAny"
	case path == "/api/aether", path == "/api/aether/status", path == "/api/aether/actions":
		// App-only: settings carry pencil endpoints and actions renew
		// the WARP key / scan. The daemon re-checks
		// connectCurrent+connectPsiphon for every call.
		return "local"
	case path == "/api/power", path == "/api/retry",
		path == "/api/proxy/restart", path == "/api/test",
		path == "/api/location",
		path == "/api/locations/ping",
		path == "/api/warp/test", path == "/api/warp/clear":
		return "connectCurrent"
	}
	// Default-deny: an unmapped API route is app-only, never any-area.
	return "local"
}

// handleEntitlement takes the app's entitlement report (local token
// only, enforced by the guard and checked again here).
func (s *dashboardServer) handleEntitlement(w http.ResponseWriter, r *http.Request) {
	if !s.d.hasLocalToken(r) {
		writeError(w, http.StatusForbidden, "only the app on this device can report entitlements")
		return
	}
	var in struct {
		Open       map[string]bool `json:"open"`
		ValidUntil int64           `json:"valid_until"`
	}
	if !readJSON(w, r, &in) {
		return
	}
	s.d.setEntitlements(in.Open, in.ValidUntil)
	writeJSON(w, http.StatusOK, map[string]bool{"locked": s.d.dashboardLocked()})
}
