package xrayengine

import (
	"encoding/json"
	"strings"
	"testing"
)

const generatedConfig = `{"inbounds":[{"tag":"socks-in","listen":"127.0.0.1","port":10808,"protocol":"socks","settings":{"auth":"noauth","udp":true}}],"outbounds":[{"tag":"proxy","protocol":"freedom"}]}`

// A generated config's socks inbound gets a random login; a second
// start (fresh config) gets a different one, and re-injecting the
// started config (Restart) keeps the same login.
func TestInjectInboundAuthGenerated(t *testing.T) {
	out, user, password := injectInboundAuth([]byte(generatedConfig))
	if user == "" || len(password) < 20 {
		t.Fatalf("credentials %q %q", user, password)
	}
	if !strings.Contains(string(out), `"auth":"password"`) ||
		!strings.Contains(string(out), `"user":"`+user+`"`) {
		t.Fatalf("injected config: %s", out)
	}
	if port, u, p := socksEndpointOf(out); port != 10808 || u != user || p != password {
		t.Fatalf("endpoint %d %q %q", port, u, p)
	}
	again, user2, password2 := injectInboundAuth(out)
	if user2 != user || password2 != password || string(again) != string(out) {
		t.Fatalf("restart changed credentials: %q %q", user2, password2)
	}
	_, user3, password3 := injectInboundAuth([]byte(generatedConfig))
	if user3 == user && password3 == password {
		t.Fatal("two starts share credentials")
	}
}

// Custom raw configs: socks/http inbounds without accounts get the
// injected login, existing accounts are kept (and made binding),
// other inbounds and fields are untouched.
func TestInjectInboundAuthCustom(t *testing.T) {
	raw := `{"inbounds":[
		{"tag":"a","port":1081,"protocol":"http","settings":{"allowTransparent":true}},
		{"tag":"b","port":1082,"protocol":"socks","settings":{"auth":"password","accounts":[{"user":"mine","pass":"secret"}]}},
		{"tag":"c","port":1083,"protocol":"dokodemo-door","settings":{"address":"example.com","port":443}}
	],"outbounds":[{"tag":"proxy","protocol":"freedom"}]}`
	out, user, password := injectInboundAuth([]byte(raw))
	if user != "mine" || password != "secret" {
		t.Fatalf("consumer credentials %q %q, want the socks account", user, password)
	}
	var cfg struct {
		Inbounds []struct {
			Tag      string         `json:"tag"`
			Settings map[string]any `json:"settings"`
		} `json:"inbounds"`
	}
	if err := json.Unmarshal(out, &cfg); err != nil {
		t.Fatal(err)
	}
	httpSettings := cfg.Inbounds[0].Settings
	if httpSettings["allowTransparent"] != false {
		t.Fatalf("http transparent kept: %v", httpSettings)
	}
	if u, p, ok := inboundAccount(httpSettings); !ok || u == "" || p == "" || u == "mine" {
		t.Fatalf("http account %q %q %v", u, p, ok)
	}
	if _, has := cfg.Inbounds[2].Settings["accounts"]; has {
		t.Fatal("dokodemo-door inbound gained accounts")
	}
}

// A config that does not parse is handed back untouched for
// LoadConfig to report.
func TestInjectInboundAuthInvalid(t *testing.T) {
	out, user, password := injectInboundAuth([]byte("{nope"))
	if string(out) != "{nope" || user != "" || password != "" {
		t.Fatalf("%q %q %q", out, user, password)
	}
}
