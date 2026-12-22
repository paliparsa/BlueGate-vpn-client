package xrayprofile

import (
	"encoding/base64"
	"strings"
	"testing"
)

func TestSecurityPkg7CustomOutboundAllowlist(t *testing.T) {
	for _, proto := range []string{"freedom", "blackhole", "dns", "loopback"} {
		raw := `{"protocol":"` + proto + `","settings":{}}`
		link := "custom://" + base64.RawURLEncoding.EncodeToString([]byte(raw))
		if _, err := ParseLink(link); err == nil {
			t.Fatalf("%s custom outbound accepted", proto)
		}
	}
	raw := `{"protocol":"vless","settings":{"address":"a.example.com","port":443,"id":"u"},"streamSettings":{"sockopt":{"dialerProxy":"direct","interface":"eth0","mark":7,"tcpFastOpen":true}}}`
	p, err := ParseLink("custom://" + base64.RawURLEncoding.EncodeToString([]byte(raw)))
	if err != nil {
		t.Fatal(err)
	}
	cfg, err := BuildConfig(p, ConfigOptions{})
	if err != nil {
		t.Fatal(err)
	}
	for _, bad := range []string{"dialerProxy", "eth0", `"mark"`} {
		if strings.Contains(string(cfg), bad) {
			t.Fatalf("dangerous sockopt %s survived: %s", bad, cfg)
		}
	}
}
