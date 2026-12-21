package xrayengine

import (
	"bytes"
	"crypto/rand"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"strings"
)

// injectInboundAuth gives every socks/http inbound in configJSON a
// per-start random login when it has none, so another local process
// (or app, on Android) cannot use the loopback inbound just by
// knowing its port. An inbound that already carries accounts keeps
// them (a custom config's own login, or this engine's injected one
// on a Restart, where the TUN/upstream consumers already hold it);
// the first socks (else http) account is returned for those
// consumers. A config that does not parse is returned untouched:
// LoadConfig reports the real error.
func injectInboundAuth(configJSON []byte) (out []byte, user, password string) {
	dec := json.NewDecoder(bytes.NewReader(configJSON))
	dec.UseNumber()
	var root map[string]any
	if dec.Decode(&root) != nil {
		return configJSON, "", ""
	}
	inbounds, _ := root["inbounds"].([]any)
	var genUser, genPassword string
	changed := false
	for _, raw := range inbounds {
		inbound, _ := raw.(map[string]any)
		if inbound == nil {
			continue
		}
		protocol, _ := inbound["protocol"].(string)
		protocol = strings.ToLower(strings.TrimSpace(protocol))
		if protocol != "socks" && protocol != "http" {
			continue
		}
		settings, _ := inbound["settings"].(map[string]any)
		if settings == nil {
			settings = map[string]any{}
			inbound["settings"] = settings
		}
		if u, p, ok := inboundAccount(settings); ok {
			// Existing login: keep it, but make it binding (a
			// socks "noauth" or http transparent inbound would
			// ignore the account). The socks account is the
			// one consumers dial with; an http-only config's
			// account stands in.
			if protocol == "socks" && settings["auth"] != "password" {
				settings["auth"] = "password"
				changed = true
			}
			if protocol == "http" && settings["allowTransparent"] == true {
				settings["allowTransparent"] = false
				changed = true
			}
			if protocol == "socks" || user == "" {
				user, password = u, p
			}
			continue
		}
		if genUser == "" {
			genUser, genPassword = randomCredentials()
		}
		settings["accounts"] = []any{map[string]any{"user": genUser, "pass": genPassword}}
		if protocol == "socks" {
			settings["auth"] = "password"
		} else {
			// Transparent mode would let unauthenticated
			// requests through beside the account.
			settings["allowTransparent"] = false
		}
		changed = true
		if protocol == "socks" || user == "" {
			user, password = genUser, genPassword
		}
	}
	if !changed {
		return configJSON, user, password
	}
	encoded, err := json.Marshal(root)
	if err != nil {
		return configJSON, "", ""
	}
	return encoded, user, password
}

// inboundAccount reads the first account of an inbound's settings
// ("accounts", or the legacy "users" spelling).
func inboundAccount(settings map[string]any) (user, password string, ok bool) {
	for _, key := range []string{"accounts", "users"} {
		list, _ := settings[key].([]any)
		for _, raw := range list {
			account, _ := raw.(map[string]any)
			if account == nil {
				continue
			}
			u, _ := account["user"].(string)
			p, _ := account["pass"].(string)
			if u != "" {
				return u, p, true
			}
		}
	}
	return "", "", false
}

// randomCredentials is one start's inbound login. A crypto/rand
// failure still returns a login (from the zero bytes) rather than
// leaving the inbound open; it cannot happen on supported systems.
func randomCredentials() (user, password string) {
	u := make([]byte, 6)
	_, _ = rand.Read(u)
	p := make([]byte, 24)
	_, _ = rand.Read(p)
	return "bg-" + hex.EncodeToString(u), base64.RawURLEncoding.EncodeToString(p)
}

// socksEndpointOf reads the socks inbound's port and login from a
// (possibly auth-injected) config, for the connection probe. It
// falls back to the first inbound's port, as before, when no socks
// inbound is named.
func socksEndpointOf(configJSON []byte) (port int, user, password string) {
	var cfg struct {
		Inbounds []struct {
			Port     int            `json:"port"`
			Protocol string         `json:"protocol"`
			Settings map[string]any `json:"settings"`
		} `json:"inbounds"`
	}
	if json.Unmarshal(configJSON, &cfg) != nil {
		return 0, "", ""
	}
	for _, in := range cfg.Inbounds {
		if strings.EqualFold(in.Protocol, "socks") && in.Port > 0 {
			u, p, _ := inboundAccount(in.Settings)
			return in.Port, u, p
		}
	}
	if len(cfg.Inbounds) > 0 {
		return cfg.Inbounds[0].Port, "", ""
	}
	return 0, "", ""
}
