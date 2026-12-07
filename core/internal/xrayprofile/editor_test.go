package xrayprofile

import (
	"encoding/json"
	"strings"
	"testing"
)

func TestSocksAndHTTPLinks(t *testing.T) {
	for _, link := range []string{
		"socks://user:pass@127.0.0.1:1080#Local",
		"http://user:pass@127.0.0.1:8080#Proxy",
		"socks://127.0.0.1:1080",
	} {
		p, err := ParseLink(link)
		if err != nil {
			t.Fatalf("%s: %v", link, err)
		}
		cfg, err := BuildConfig(p, ConfigOptions{})
		if err != nil {
			t.Fatalf("%s build: %v", link, err)
		}
		if !strings.Contains(string(cfg), `"protocol": "`+string(p.Protocol)+`"`) {
			t.Errorf("%s: outbound protocol missing in %s", link, cfg)
		}
		back, err := p.Link()
		if err != nil {
			t.Fatalf("%s link: %v", link, err)
		}
		if _, err := ParseLink(back); err != nil {
			t.Errorf("%s round-trip %q: %v", link, back, err)
		}
	}
}

func TestCustomJSONProfile(t *testing.T) {
	raw := `{"protocol":"vless","settings":{"vnext":[{"address":"example.com","port":443,"users":[{"id":"u","encryption":"none"}]}]},"streamSettings":{"network":"ws"}}`
	p := &Profile{Protocol: ProtocolCustom, Name: "Mine", CustomJSON: raw}
	link, err := p.Link()
	if err != nil {
		t.Fatal(err)
	}
	parsed, err := ParseLink(link)
	if err != nil {
		t.Fatal(err)
	}
	if parsed.Address != "example.com" || parsed.Port != 443 {
		t.Errorf("address = %s:%d", parsed.Address, parsed.Port)
	}
	cfg, err := BuildConfig(parsed, ConfigOptions{})
	if err != nil {
		t.Fatal(err)
	}
	var decoded struct {
		Outbounds []map[string]any `json:"outbounds"`
	}
	if err := json.Unmarshal(cfg, &decoded); err != nil {
		t.Fatal(err)
	}
	proxy := decoded.Outbounds[0]
	if proxy["tag"] != "proxy" || proxy["protocol"] != "vless" {
		t.Errorf("proxy outbound = %v", proxy)
	}
	if _, ok := proxy["streamSettings"]; !ok {
		t.Errorf("custom streamSettings dropped: %v", proxy)
	}
	if _, err := ParseLink("custom://e30="); err == nil {
		t.Error("custom without protocol accepted")
	}
}

func TestECHRoundTrip(t *testing.T) {
	p, err := ParseLink("vless://u@example.com:443?security=tls&sni=example.com&ech=ECHDATA#x")
	if err != nil {
		t.Fatal(err)
	}
	if p.EchConfigList != "ECHDATA" {
		t.Fatalf("ech = %q", p.EchConfigList)
	}
	cfg, err := BuildConfig(p, ConfigOptions{})
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(cfg), `"echConfigList": "ECHDATA"`) {
		t.Errorf("ech missing in config: %s", cfg)
	}
	link, err := p.Link()
	if err != nil || !strings.Contains(link, "ech=ECHDATA") {
		t.Errorf("link = %q err = %v", link, err)
	}
}
