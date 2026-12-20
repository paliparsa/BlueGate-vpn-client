package service

import (
	"bytes"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"embed"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"math/big"
	"net"
	"net/http"
	"net/netip"
	"net/url"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"

	"golang.org/x/crypto/bcrypt"
)

//go:embed web
var webFiles embed.FS

// The dashboard icon is base64 text in the repository (the icons are
// binary; app/tool/app_icons.py makes it from the logo), decoded
// here so a plain `go build` carries the current logo.
//
//go:embed web/icon.png.b64
var webIconBase64 string

var webIcon = func() []byte {
	data, _ := base64.StdEncoding.DecodeString(
		strings.Join(strings.Fields(webIconBase64), ""))
	return data
}()

// The site root's page and the page of an expired sign-in link.
//
//go:embed pages
var pageFiles embed.FS

const (
	sessionCookieName = "fvpn_session"
	// sessionLifetime bounds a stolen dashboard cookie; the app link can
	// always mint a fresh session.
	sessionLifetime     = 7 * 24 * time.Hour
	failedLoginDelay    = time.Second
	maxRequestBodyBytes = 1 << 20
	minPasswordLength   = 12
	// A sign-in link from the app works once, within loginLinkLifetime; at
	// most maxLoginLinks wait at a time.
	loginLinkLifetime = 15 * time.Minute
	maxLoginLinks     = 16
)

// dashboardServer serves the web dashboard and its JSON API. Without a
// configured username it requires no login, which is meant for loopback
// use; with one, API calls need a session cookie from POST /api/session.
//
// A session cookie is signed rather than stored: "<expiry>.<HMAC-SHA256 of
// the expiry, username, and password hash>" under the data folder's
// session key (dashboard.key). It survives restarts and stays valid for
// sessionLifetime, until the username or password changes (which signs
// everyone out) or it is signed out.
type dashboardServer struct {
	d *Daemon

	mu       sync.Mutex
	server   *http.Server
	listener net.Listener
	// extra is the loopback companion when the dashboard listens on a
	// specific non-loopback address, so token calls stay on loopback.
	extraServer   *http.Server
	extraListener net.Listener
	// signedOut are cookies signed out since the start, until they expire.
	signedOut map[string]time.Time
	// links are the unused sign-in links, by code, with their expiry.
	links map[string]time.Time
	// loginFails/lockedUntil rate-limit password guessing per address.
	loginFails  map[string][]time.Time
	lockedUntil map[string]time.Time
}

func newDashboardServer(d *Daemon) *dashboardServer {
	s := &dashboardServer{d: d, signedOut: make(map[string]time.Time), links: make(map[string]time.Time),
		loginFails: make(map[string][]time.Time), lockedUntil: make(map[string]time.Time)}
	s.loadRevoked()
	return s
}

// revokedPath persists signed-out session hashes across restarts.
func (s *dashboardServer) revokedPath() string {
	if s.d == nil || s.d.paths.SessionKey == "" {
		return ""
	}
	return filepath.Join(filepath.Dir(s.d.paths.SessionKey), "dashboard-revoked.json")
}

func sessionHash(value string) string {
	sum := sha256.Sum256([]byte(value))
	return hex.EncodeToString(sum[:])
}

func (s *dashboardServer) loadRevoked() {
	path := s.revokedPath()
	if path == "" {
		return
	}
	data, err := os.ReadFile(path)
	if err != nil {
		return
	}
	var stored map[string]int64
	if json.Unmarshal(data, &stored) != nil {
		return
	}
	now := time.Now()
	for hash, expiry := range stored {
		if exp := time.Unix(expiry, 0); now.Before(exp) {
			s.signedOut[hash] = exp
		}
	}
}

// saveRevokedLocked persists s.signedOut (hashes only); caller holds s.mu.
func (s *dashboardServer) saveRevokedLocked() {
	path := s.revokedPath()
	if path == "" {
		return
	}
	now := time.Now()
	stored := make(map[string]int64, len(s.signedOut))
	for hash, expiry := range s.signedOut {
		if now.Before(expiry) {
			stored[hash] = expiry.Unix()
		}
	}
	data, err := json.Marshal(stored)
	if err != nil {
		return
	}
	tmp := path + ".tmp"
	if os.WriteFile(tmp, data, 0o600) == nil {
		_ = os.Rename(tmp, path)
	}
}

// sessionToken signs a session for cfg's login that ends at expiry. The
// random nonce makes every login a distinct, individually revocable
// session (logout cannot be undone by logging in again in the same second).
func (s *dashboardServer) sessionToken(cfg config.Dashboard, expiry time.Time, nonce string) string {
	stamp := strconv.FormatInt(expiry.Unix(), 10)
	mac := hmac.New(sha256.New, s.d.sessionKey)
	mac.Write([]byte(stamp + "\x00" + nonce + "\x00" + cfg.Username + "\x00" + cfg.PasswordHash))
	return stamp + "." + nonce + "." + hex.EncodeToString(mac.Sum(nil))
}

// start listens on addr and serves in the background.
func (s *dashboardServer) start(addr string) error {
	if !s.d.privateDashboard && dashboardExposedWithoutLogin(s.d.config()) {
		// Without a login the dashboard answers this computer only.
		if _, port, err := net.SplitHostPort(addr); err == nil {
			addr = net.JoinHostPort("127.0.0.1", port)
		}
		logx.Warn("the dashboard has no login, so it answers this computer only addr=%s; set dashboard.username and a password to open it to other devices", addr)
	}
	ln, err := listenTCP(ListenerDashboard, addr)
	if err != nil {
		return err
	}
	srv := &http.Server{
		Handler:           s.handler(),
		ReadHeaderTimeout: 10 * time.Second,
		IdleTimeout:       2 * time.Minute,
	}
	var extraSrv *http.Server
	var extraLn net.Listener
	if host, port, err := net.SplitHostPort(addr); err == nil {
		if ip := net.ParseIP(host); ip != nil && !ip.IsLoopback() && !ip.IsUnspecified() {
			if eln, err := listenTCP(ListenerDashboard, net.JoinHostPort("127.0.0.1", port)); err == nil {
				extraLn = eln
				extraSrv = &http.Server{Handler: s.handler(), ReadHeaderTimeout: 10 * time.Second, IdleTimeout: 2 * time.Minute}
			} else {
				logx.Warn("dashboard loopback companion failed err=%s", logx.Err(err))
			}
		}
	}
	s.mu.Lock()
	s.server, s.listener = srv, ln
	s.extraServer, s.extraListener = extraSrv, extraLn
	s.mu.Unlock()
	go func() {
		if err := srv.Serve(ln); err != nil && !errors.Is(err, http.ErrServerClosed) {
			logx.Error("dashboard stopped err=%s", logx.Err(err))
		}
	}()
	if extraSrv != nil {
		go func() { _ = extraSrv.Serve(extraLn) }()
	}
	cfg := s.d.config()
	listening := ln.Addr().String()
	network := ""
	if urls := networkURLs(listening, appPath); len(urls) > 0 {
		network = " network=" + strings.Join(urls, ",")
	}
	logx.Info("dashboard listening listen=%s url=http://%s%s%s login_required=%v token_only=%v", listening, displayAddr(listening), appPath, network, cfg.Dashboard.Username != "", s.d.tokenOnly.Load())
	return nil
}

// interfaceAddrs lists this computer's addresses; tests replace it.
var interfaceAddrs = net.InterfaceAddrs

// maxNetworkURLs bounds the addresses networkURLs lists.
const maxNetworkURLs = 4

// networkURLs are the dashboard's addresses for other devices when it
// listens on every address (0.0.0.0 or ::): one for each IPv4 address of
// this computer but loopback and link-local. Its URL in the log shows
// 127.0.0.1, which only this computer can open.
func networkURLs(addr, path string) []string {
	host, port, err := net.SplitHostPort(addr)
	if err != nil {
		return nil
	}
	if ip, err := netip.ParseAddr(host); err != nil || !ip.IsUnspecified() {
		return nil
	}
	addrs, err := interfaceAddrs()
	if err != nil {
		return nil
	}
	var urls []string
	for _, a := range addrs {
		prefix, err := netip.ParsePrefix(a.String())
		if err != nil {
			continue
		}
		ip := prefix.Addr().Unmap()
		if !ip.Is4() || ip.IsLoopback() || ip.IsLinkLocalUnicast() {
			continue
		}
		urls = append(urls, "http://"+net.JoinHostPort(ip.String(), port)+path)
		if len(urls) == maxNetworkURLs {
			break
		}
	}
	return urls
}

// moveTo switches the dashboard to a new address, keeping the old one when
// the new address cannot be used.
func (s *dashboardServer) moveTo(addr string) {
	s.mu.Lock()
	old, oldExtra := s.server, s.extraServer
	s.mu.Unlock()
	if err := s.start(addr); err != nil {
		logx.Error("moving the dashboard failed; keeping the previous address addr=%s err=%s", addr, logx.Err(err))
		return
	}
	if old != nil {
		_ = old.Close()
	}
	if oldExtra != nil {
		_ = oldExtra.Close()
	}
}

// close stops the dashboard and ends open connections, including log
// streams.
func (s *dashboardServer) close() {
	s.mu.Lock()
	srv, extra := s.server, s.extraServer
	s.server, s.listener = nil, nil
	s.extraServer, s.extraListener = nil, nil
	s.mu.Unlock()
	if srv != nil {
		_ = srv.Close()
	}
	if extra != nil {
		_ = extra.Close()
	}
}

// The dashboard page lives under appPath; the site root shows a plain
// "running" page that does not name the program.
const appPath = "/app/"

func (s *dashboardServer) handler() http.Handler {
	mux := http.NewServeMux()
	static, _ := fs.Sub(webFiles, "web")
	mux.HandleFunc("GET "+appPath+"icon.png", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "image/png")
		_, _ = w.Write(webIcon)
	})
	mux.Handle("GET "+appPath, http.StripPrefix(appPath, http.FileServerFS(static)))
	mux.HandleFunc("GET "+appPath+"flags/{file}", s.handleFlag)
	mux.HandleFunc("GET "+appPath+"login/{code}", s.handleLinkLogin)
	mux.HandleFunc("GET /{$}", s.handleRoot)
	// The desktop app loads flags from here.
	mux.HandleFunc("GET /flags/{file}", s.handleFlag)

	mux.HandleFunc("GET /api/session", s.handleSessionInfo)
	mux.HandleFunc("POST /api/session", s.handleLogin)
	mux.HandleFunc("DELETE /api/session", s.handleLogout)
	mux.HandleFunc("POST /api/session/link", s.handleLoginLink)
	mux.HandleFunc("POST /api/dashboard/set-login", s.handleSetLogin)
	mux.HandleFunc("POST /api/entitlement", s.handleEntitlement)
	mux.HandleFunc("POST /api/open-folder", s.handleOpenFolder)

	mux.HandleFunc("GET /api/status", s.handleStatus)
	mux.HandleFunc("POST /api/test", s.handleConnectionTest)
	mux.HandleFunc("POST /api/delay", s.handleDelay)
	mux.HandleFunc("POST /api/proxy/restart", s.handleProxyRestart)
	mux.HandleFunc("POST /api/system-proxy", s.handleSystemProxy)
	mux.HandleFunc("POST /api/system-proxy/applied", s.handleSystemProxyApplied)
	mux.HandleFunc("POST /api/engine", s.handleEngine)
	mux.HandleFunc("POST /api/engine/delay", s.handleEngineDelay)
	mux.HandleFunc("GET /api/aether/status", s.handleAether)
	mux.HandleFunc("POST /api/aether", s.handleAether)
	mux.HandleFunc("POST /api/aether/actions", s.handleAetherAction)
	mux.HandleFunc("POST /api/power", s.handlePower)
	mux.HandleFunc("POST /api/retry", s.handleRetry)

	mux.HandleFunc("GET /api/accounts", s.handleAccounts)
	mux.HandleFunc("GET /api/usage", s.handleUsage)
	mux.HandleFunc("DELETE /api/usage", s.handleUsageReset)
	mux.HandleFunc("POST /api/accounts/order", s.handleAccountOrder)
	mux.HandleFunc("POST /api/accounts/{id}/activate", s.handleAccountActivate)
	mux.HandleFunc("POST /api/accounts/{id}/enabled", s.handleAccountEnabled)
	mux.HandleFunc("POST /api/accounts/{id}/refresh", s.handleAccountRefresh)
	mux.HandleFunc("DELETE /api/accounts/{id}", s.handleAccountRemove)
	mux.HandleFunc("POST /api/backup", s.handleBackupExport)
	mux.HandleFunc("POST /api/backup/inspect", s.handleBackupInspect)
	mux.HandleFunc("POST /api/backup/import", s.handleBackupImport)

	mux.HandleFunc("POST /api/signin", s.handleSignInStart)
	// The literal path wins over the {id} patterns below; ids are 24 hex
	// characters, never "browser".
	mux.HandleFunc("POST /api/signin/browser", s.handleSignInBrowser)
	mux.HandleFunc("POST /api/signin/browser/proxy", s.handleSignInProxyOpen)
	mux.HandleFunc("DELETE /api/signin/browser/proxy", s.handleSignInProxyClose)
	mux.HandleFunc("GET /api/signin/{id}", s.handleSignInGet)
	mux.HandleFunc("POST /api/signin/{id}", s.handleSignInAnswer)
	mux.HandleFunc("DELETE /api/signin/{id}", s.handleSignInCancel)

	mux.HandleFunc("GET /api/settings", s.handleSettingsGet)
	mux.HandleFunc("PUT /api/settings", s.handleSettingsPut)
	mux.HandleFunc("POST /api/settings/reset", s.handleSettingsReset)
	mux.HandleFunc("GET /api/locations", s.handleLocations)
	mux.HandleFunc("POST /api/locations/ping", s.handleLocationPing)
	mux.HandleFunc("GET /api/warp", s.handleWarp)
	mux.HandleFunc("POST /api/warp/test", s.handleWarpTest)
	mux.HandleFunc("POST /api/warp/clear", s.handleWarpClear)
	mux.HandleFunc("GET /api/edges", s.handleEdges)
	mux.HandleFunc("POST /api/location", s.handleSetLocation)
	mux.HandleFunc("POST /api/dns/test", s.handleDNSTest)
	mux.HandleFunc("POST /api/relay/test", s.handleRelayTest)
	mux.HandleFunc("POST /api/upstream-proxy/test", s.handleUpstreamTest)
	mux.HandleFunc("GET /api/routing", s.handleRouting)
	mux.HandleFunc("POST /api/routing/update", s.handleRoutingUpdate)
	mux.HandleFunc("POST /api/routing/test", s.handleRoutingTest)
	mux.HandleFunc("GET /api/tun/programs", s.handleTunPrograms)
	mux.HandleFunc("POST /api/app/exit", s.handleAppExit)

	mux.HandleFunc("GET /api/logs", s.handleLogs)
	mux.HandleFunc("GET /api/connections", s.handleConnections)
	mux.HandleFunc("DELETE /api/connections", s.handleConnectionsClear)
	mux.HandleFunc("GET /api/logs/stream", s.handleLogStream)
	return s.guard(mux)
}

// guard applies the dashboard's request policy:
//   - without a login, only requests addressed to an IP literal or
//     "localhost" are served, which defeats DNS rebinding;
//   - state-changing requests must be JSON and same-origin, so ordinary
//     web pages cannot submit them (CSRF);
//   - with a login, API calls need a valid session cookie;
//   - a valid local token (X-Local-Token, read from the data folder by the
//     tray) replaces both the Host check and the login. Browsers cannot
//     attach that header cross-origin without a CORS preflight, which the
//     dashboard never grants.
func (s *dashboardServer) guard(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		h := w.Header()
		h.Set("X-Content-Type-Options", "nosniff")
		h.Set("X-Frame-Options", "DENY")
		h.Set("Referrer-Policy", "no-referrer")
		h.Set("Content-Security-Policy", "default-src 'self'; img-src 'self' data:; style-src 'self'; script-src 'self'; connect-src 'self'; frame-ancestors 'none'")
		if strings.HasPrefix(r.URL.Path, "/flags/") || strings.HasPrefix(r.URL.Path, appPath+"flags/") {
			h.Set("Cache-Control", "public, max-age=604800")
		} else {
			h.Set("Cache-Control", "no-store")
		}

		cfg := s.d.config()
		local := s.d.hasLocalToken(r)
		loginRequired := (cfg.Dashboard.Username != "" || s.d.tokenOnly.Load()) && !local
		if !loginRequired && !local && !hostIsAddress(r.Host) {
			writeError(w, http.StatusForbidden, "open the dashboard by IP address or localhost")
			return
		}
		if r.Method != http.MethodGet && r.Method != http.MethodHead {
			if !strings.HasPrefix(r.Header.Get("Content-Type"), "application/json") {
				writeError(w, http.StatusUnsupportedMediaType, "requests must be JSON")
				return
			}
			if origin := r.Header.Get("Origin"); origin != "" && !originMatchesHost(origin, r.Host) {
				writeError(w, http.StatusForbidden, "cross-origin request refused")
				return
			}
			r.Body = http.MaxBytesReader(w, r.Body, maxRequestBodyBytes)
		}
		if loginRequired && strings.HasPrefix(r.URL.Path, "/api/") && r.URL.Path != "/api/session" && !s.validSession(r) {
			writeError(w, http.StatusUnauthorized, "login required")
			return
		}
		// The BlueGate entitlement gate: a browser session, however it
		// was obtained and whatever address or path it used, reaches
		// only what the app's sign-in opened. The app itself (local
		// token) is never gated; it is what reports the entitlements.
		if s.d.entitlementGate.Load() && !local && strings.HasPrefix(r.URL.Path, "/api/") && r.URL.Path != "/api/session" {
			area := entitlementArea(r.Method, r.URL.Path)
			// Turning off, removing an account, and disabling an account
			// are always allowed: a locked gate must never trap traffic
			// or credentials in place.
			always := false
			if r.Method == http.MethodDelete && strings.HasPrefix(r.URL.Path, "/api/accounts/") {
				always = true
			}
			if r.Method == http.MethodPost && (r.URL.Path == "/api/power" || strings.HasSuffix(r.URL.Path, "/enabled")) {
				body, _ := io.ReadAll(io.LimitReader(r.Body, maxRequestBodyBytes))
				r.Body = io.NopCloser(bytes.NewReader(body))
				var probe struct {
					On      *bool `json:"on"`
					Enabled *bool `json:"enabled"`
				}
				if json.Unmarshal(body, &probe) == nil {
					always = (r.URL.Path == "/api/power" && probe.On != nil && !*probe.On) ||
						(strings.HasSuffix(r.URL.Path, "/enabled") && probe.Enabled != nil && !*probe.Enabled)
				}
			}
			if !always && (area == "local" || !s.d.entitlementOpen(area)) {
				writeJSON(w, http.StatusForbidden, map[string]any{
					"error":  "locked: sign in in the BlueGate app to use the web dashboard",
					"locked": true,
				})
				return
			}
		}
		next.ServeHTTP(w, r)
	})
}

func (s *dashboardServer) handleSessionInfo(w http.ResponseWriter, r *http.Request) {
	cfg := s.d.config()
	required := cfg.Dashboard.Username != "" || s.d.tokenOnly.Load()
	locked := s.d.dashboardLocked()
	writeJSON(w, http.StatusOK, map[string]bool{
		"login_required": required,
		"authenticated":  (!required || s.validSession(r)) && !locked,
		// Only the app's sign-in link opens it: there is no password.
		"app_only": s.d.tokenOnly.Load() && cfg.Dashboard.Username == "",
		// Locked behind the app's BlueGate sign-in (v1.57.0): the
		// page shows the locked notice instead of the dashboard,
		// whatever cookie or address brought the browser here.
		"locked": locked,
	})
}

func (s *dashboardServer) handleLogin(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Username string `json:"username"`
		Password string `json:"password"`
	}
	if !readJSON(w, r, &in) {
		return
	}
	cfg := s.d.config()
	if s.d.dashboardLocked() {
		// The dashboard password is not a way around the app's
		// BlueGate sign-in.
		writeError(w, http.StatusForbidden, "locked: sign in in the BlueGate app to use the web dashboard")
		return
	}
	if cfg.Dashboard.Username == "" {
		if s.d.tokenOnly.Load() {
			// No login to check: only the app's sign-in link opens it.
			writeError(w, http.StatusUnauthorized, "open the web dashboard from the app")
			return
		}
		writeJSON(w, http.StatusOK, map[string]bool{"authenticated": true})
		return
	}
	remoteIP, _, _ := net.SplitHostPort(r.RemoteAddr)
	if remoteIP == "" {
		remoteIP = r.RemoteAddr
	}
	s.mu.Lock()
	if until := s.lockedUntil[remoteIP]; time.Now().Before(until) {
		s.mu.Unlock()
		writeError(w, http.StatusTooManyRequests, "too many failed logins; try again later")
		return
	}
	s.mu.Unlock()
	userOK := subtle.ConstantTimeCompare([]byte(in.Username), []byte(cfg.Dashboard.Username)) == 1
	passOK := bcrypt.CompareHashAndPassword([]byte(cfg.Dashboard.PasswordHash), []byte(in.Password)) == nil
	if !userOK || !passOK {
		now := time.Now()
		s.mu.Lock()
		fails := s.loginFails[remoteIP][:0]
		for _, at := range s.loginFails[remoteIP] {
			if now.Sub(at) < 15*time.Minute {
				fails = append(fails, at)
			}
		}
		fails = append(fails, now)
		s.loginFails[remoteIP] = fails
		if len(fails) >= 5 {
			s.lockedUntil[remoteIP] = now.Add(15 * time.Minute)
			delete(s.loginFails, remoteIP)
		}
		s.mu.Unlock()
		time.Sleep(failedLoginDelay)
		logx.Warn("dashboard login failed remote=%s", r.RemoteAddr)
		writeError(w, http.StatusUnauthorized, "wrong username or password")
		return
	}
	s.mu.Lock()
	delete(s.loginFails, remoteIP)
	delete(s.lockedUntil, remoteIP)
	s.mu.Unlock()
	s.setSession(w, r, cfg.Dashboard)
	writeJSON(w, http.StatusOK, map[string]bool{"authenticated": true})
}

// setSession gives the browser a session cookie for login.
func (s *dashboardServer) setSession(w http.ResponseWriter, r *http.Request, login config.Dashboard) {
	expiry := time.Now().Add(sessionLifetime)
	var b [16]byte
	_, _ = rand.Read(b[:])
	http.SetCookie(w, &http.Cookie{
		Name: sessionCookieName, Value: s.sessionToken(login, expiry, hex.EncodeToString(b[:])), Path: "/", HttpOnly: true,
		SameSite: http.SameSiteStrictMode, MaxAge: int(sessionLifetime / time.Second), Expires: expiry,
		Secure: r != nil && r.TLS != nil,
	})
}

// handleLoginLink makes a sign-in link for the app (local token only): the
// app opens it in the browser, which is then signed in without the
// password. It works once, within loginLinkLifetime, whatever the login is
// meanwhile.
func (s *dashboardServer) handleLoginLink(w http.ResponseWriter, r *http.Request) {
	if !s.d.hasLocalToken(r) {
		writeError(w, http.StatusForbidden, "only the app on this device can make a sign-in link")
		return
	}
	var b [32]byte
	if _, err := rand.Read(b[:]); err != nil {
		writeError(w, http.StatusInternalServerError, err.Error())
		return
	}
	code := hex.EncodeToString(b[:])
	now := time.Now()
	s.mu.Lock()
	oldest := ""
	for c, expiry := range s.links {
		if now.After(expiry) {
			delete(s.links, c)
		} else if oldest == "" || expiry.Before(s.links[oldest]) {
			oldest = c
		}
	}
	if len(s.links) >= maxLoginLinks {
		delete(s.links, oldest)
	}
	s.links[code] = now.Add(loginLinkLifetime)
	s.mu.Unlock()
	writeJSON(w, http.StatusOK, map[string]any{
		"path":       appPath + "login/" + code,
		"expires_in": int(loginLinkLifetime / time.Second),
	})
}

// handleLinkLogin signs the browser in with a link from handleLoginLink and
// goes on to the dashboard; a used, expired, or unknown link shows the
// expired page.
func (s *dashboardServer) handleLinkLogin(w http.ResponseWriter, r *http.Request) {
	code := r.PathValue("code")
	s.mu.Lock()
	expiry, ok := s.links[code]
	delete(s.links, code)
	s.mu.Unlock()
	if !ok || time.Now().After(expiry) {
		writePage(w, http.StatusGone, "pages/expired.html")
		return
	}
	if login := s.d.config().Dashboard; login.Username != "" || s.d.tokenOnly.Load() {
		s.setSession(w, r, login)
	}
	logx.Info("dashboard signed in with a link from the app remote=%s", r.RemoteAddr)
	http.Redirect(w, r, appPath, http.StatusSeeOther)
}

// handleRoot shows the site root's "running" page.
func (s *dashboardServer) handleRoot(w http.ResponseWriter, r *http.Request) {
	writePage(w, http.StatusOK, "pages/root.html")
}

// writePage sends one of the self-contained pages: inline styles, no
// scripts, nothing loaded from elsewhere.
func writePage(w http.ResponseWriter, status int, name string) {
	data, err := pageFiles.ReadFile(name)
	if err != nil {
		http.Error(w, "page missing", http.StatusInternalServerError)
		return
	}
	h := w.Header()
	h.Set("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'")
	h.Set("Content-Type", "text/html; charset=utf-8")
	w.WriteHeader(status)
	_, _ = w.Write(data)
}

func (s *dashboardServer) handleLogout(w http.ResponseWriter, r *http.Request) {
	if cookie, err := r.Cookie(sessionCookieName); err == nil {
		s.mu.Lock()
		for value, expiry := range s.signedOut {
			if time.Now().After(expiry) {
				delete(s.signedOut, value)
			}
		}
		s.signedOut[sessionHash(cookie.Value)] = time.Now().Add(sessionLifetime)
		s.saveRevokedLocked()
		s.mu.Unlock()
	}
	http.SetCookie(w, &http.Cookie{Name: sessionCookieName, Value: "", Path: "/", MaxAge: -1, HttpOnly: true, SameSite: http.SameSiteStrictMode})
	writeJSON(w, http.StatusOK, map[string]bool{"authenticated": false})
}

func (s *dashboardServer) validSession(r *http.Request) bool {
	cookie, err := r.Cookie(sessionCookieName)
	if err != nil {
		return false
	}
	parts := strings.Split(cookie.Value, ".")
	if len(parts) != 3 || len(parts[1]) != 32 {
		return false
	}
	unix, err := strconv.ParseInt(parts[0], 10, 64)
	if err != nil || time.Now().After(time.Unix(unix, 0)) {
		return false
	}
	want := s.sessionToken(s.d.config().Dashboard, time.Unix(unix, 0), parts[1])
	if !hmac.Equal([]byte(cookie.Value), []byte(want)) {
		return false
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	_, out := s.signedOut[sessionHash(cookie.Value)]
	return !out
}

// handleSetLogin gives the panel a new login: the username and password in
// the body, a random one for each left empty; it answers both. Only the
// program on this computer (the status screen, holding the local token)
// may call it: it is the way back in after a forgotten password.
func (s *dashboardServer) handleSetLogin(w http.ResponseWriter, r *http.Request) {
	if !s.d.hasLocalToken(r) {
		writeError(w, http.StatusForbidden, "only the program on this computer can set the panel login")
		return
	}
	var body struct {
		Username string `json:"username"`
		Password string `json:"password"`
	}
	if !readJSON(w, r, &body) {
		return
	}
	username, password, err := s.d.SetDashboardLogin(body.Username, body.Password)
	if errors.Is(err, errBadPanelLogin) {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	if err != nil {
		writeError(w, http.StatusInternalServerError, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]string{"username": username, "password": password})
}

// SetDashboardLogin replaces the panel login with username and password, a
// random one for each left empty (PanelLogin), and returns them; every
// signed-in browser is signed out.
func (d *Daemon) SetDashboardLogin(username, password string) (string, string, error) {
	username, password, err := PanelLogin(username, password)
	if err != nil {
		return "", "", err
	}
	cfg := d.config()
	cfg.Dashboard.Username = username
	if _, err := d.updateSettings(cfg, &password); err != nil {
		return "", "", err
	}
	logx.Info("panel login set on this computer username=%s", username)
	return username, password, nil
}

// errBadPanelLogin is a username or password PanelLogin refuses.
var errBadPanelLogin = errors.New("bad panel login")

// PanelLogin is the panel login someone asked for: the username and the
// password as given, or a random one for each left empty (PanelUsername;
// 16 letters and digits).
func PanelLogin(username, password string) (string, string, error) {
	username = strings.TrimSpace(username)
	if username == "" {
		username = PanelUsername()
	}
	if len(username) > 64 || strings.ContainsAny(username, ": \t") {
		return "", "", fmt.Errorf("%w: the username has at most 64 characters, without spaces or ':'", errBadPanelLogin)
	}
	if password == "" {
		password = randomText(16, passwordAlphabet)
	}
	if len(password) < minPasswordLength {
		return "", "", fmt.Errorf("%w: the password must have at least %d characters", errBadPanelLogin, minPasswordLength)
	}
	return username, password, nil
}

// ServerLogin is what SetupServer chose for a new headless install.
type ServerLogin struct {
	DashboardUsername, DashboardPassword string
	ProxyUsername, ProxyPassword         string
	DashboardPort, ProxyPort             string
}

// SetupServer opens the dashboard and the proxy to the network for a new
// headless install (install.sh), each behind its own login: the dashboard
// login for username (a random one, PanelUsername, when empty or "-") with
// a random password, and a random proxy login (ProxyUsername), so the proxy
// can be shared on the local network. The ports stay as configured.
func SetupServer(cfg *config.Config, username string) (ServerLogin, error) {
	if strings.TrimSpace(username) == "-" {
		username = ""
	}
	username, password, err := PanelLogin(username, "")
	if err != nil {
		return ServerLogin{}, err
	}
	login := ServerLogin{
		DashboardUsername: username,
		DashboardPassword: password,
		ProxyUsername:     ProxyUsername(),
		ProxyPassword:     randomText(16, passwordAlphabet),
		DashboardPort:     listenPort(cfg.Dashboard.Listen, "10820"),
		ProxyPort:         listenPort(cfg.Proxy.Listen, "10810"),
	}
	hash, err := HashDashboardPassword(login.DashboardPassword)
	if err != nil {
		return ServerLogin{}, err
	}
	cfg.Dashboard.Username, cfg.Dashboard.PasswordHash = username, hash
	cfg.Dashboard.Listen = net.JoinHostPort("0.0.0.0", login.DashboardPort)
	cfg.Proxy.Listen = net.JoinHostPort("0.0.0.0", login.ProxyPort)
	cfg.Proxy.Username, cfg.Proxy.Password = login.ProxyUsername, login.ProxyPassword
	return login, cfg.Validate()
}

// ProxyUsername is a random proxy username: "proxy" and four digits, such
// as proxy4827 (no 0 or 1, which read like O and l).
func ProxyUsername() string { return "proxy" + randomText(4, "23456789") }

// PanelUsername is a random dashboard username, such as panel5354.
func PanelUsername() string { return "panel" + randomText(4, "23456789") }

// listenPort is the port of a listen address, or fallback.
func listenPort(listen, fallback string) string {
	if _, port, err := net.SplitHostPort(listen); err == nil && port != "" {
		return port
	}
	return fallback
}

// passwordAlphabet leaves out look-alikes such as 0, O, 1, l, and I.
const passwordAlphabet = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789"

// randomText returns n characters drawn from alphabet (which leaves out
// look-alikes such as 0, O, 1, l, and I).
func randomText(n int, alphabet string) string {
	out := make([]byte, n)
	for i := range out {
		k, err := rand.Int(rand.Reader, big.NewInt(int64(len(alphabet))))
		if err != nil {
			panic(err) // crypto/rand does not fail on supported systems
		}
		out[i] = alphabet[k.Int64()]
	}
	return string(out)
}

// HashDashboardPassword returns the bcrypt hash stored in config.json.
func HashDashboardPassword(password string) (string, error) {
	if len(password) < minPasswordLength {
		return "", fmt.Errorf("the dashboard password must have at least %d characters", minPasswordLength)
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)
	if err != nil {
		return "", err
	}
	return string(hash), nil
}

// hostIsAddress reports whether a Host header names an IP literal or
// localhost rather than a DNS name.
func hostIsAddress(host string) bool {
	if h, _, err := net.SplitHostPort(host); err == nil {
		host = h
	}
	host = strings.Trim(host, "[]")
	return strings.EqualFold(host, "localhost") || net.ParseIP(host) != nil
}

func originMatchesHost(origin, host string) bool {
	u, err := url.Parse(origin)
	return err == nil && strings.EqualFold(u.Host, host)
}

// displayAddr turns an unspecified listen address into a usable URL host.
func displayAddr(addr string) string {
	host, port, err := net.SplitHostPort(addr)
	if err != nil {
		return addr
	}
	if ip := net.ParseIP(host); ip != nil && ip.IsUnspecified() {
		host = "127.0.0.1"
	}
	return net.JoinHostPort(host, port)
}

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(v)
}

func writeError(w http.ResponseWriter, status int, message string) {
	writeJSON(w, status, map[string]string{"error": message})
}

func readJSON(w http.ResponseWriter, r *http.Request, v any) bool {
	dec := json.NewDecoder(r.Body)
	dec.DisallowUnknownFields()
	if err := dec.Decode(v); err != nil {
		writeError(w, http.StatusBadRequest, "invalid request: "+err.Error())
		return false
	}
	return true
}
