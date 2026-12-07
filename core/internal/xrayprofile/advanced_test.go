package xrayprofile

import (
	"strings"
	"testing"
)

func TestAdvancedFieldsRoundTripAndConfig(t *testing.T) {
	link := "vless://" + testUUID + "@a.example.com:443?type=ws&path=%2Fws&security=tls&sni=a.example.com" +
		"&dialMode=oob.0&tcpUserTimeout=5000&targetStrategy=UseIPv4&browserDialer=OkHttp" +
		"&finalMask=%7B%22tcp%22%3A%5B%7B%22type%22%3A%22fragment%22%7D%5D%7D" +
		"&curvePreferences=X25519&sessionResumption=1&verifyPeerCertByName=a.example.com&pinnedCA256=abc123#A"
	p := mustParse(t, link)
	if p.DialMode != "oob.0" || p.TCPUserTimeout != 5000 || p.TargetStrategy != "UseIPv4" ||
		p.BrowserDialer != "OkHttp" || p.CurvePreferences != "X25519" || !p.SessionResumption ||
		p.VerifyPeerCertByName != "a.example.com" || p.PinnedCA256 != "abc123" {
		t.Fatalf("advanced fields not parsed: %+v", p)
	}
	again, err := p.Link()
	if err != nil {
		t.Fatal(err)
	}
	p2 := mustParse(t, again)
	if p2.DialMode != p.DialMode || p2.FinalMask != p.FinalMask || !p2.SessionResumption {
		t.Fatalf("round-trip lost fields: %+v", p2)
	}
	cfg, err := BuildConfig(p, ConfigOptions{})
	if err != nil {
		t.Fatal(err)
	}
	for _, want := range []string{
		`"targetStrategy": "UseIPv4"`, `"dialMode": "oob.0"`,
		`"tcpUserTimeout": 5000`, `"browserDialer": "OkHttp"`,
		`"finalmask"`, `"curvePreferences"`, `"enableSessionResumption": true`,
		`"verifyPeerCertByName": "a.example.com"`,
		`"pinnedPeerCertificateChainSha256": "abc123"`,
	} {
		if !strings.Contains(string(cfg), want) {
			t.Errorf("config missing %s", want)
		}
	}
}
