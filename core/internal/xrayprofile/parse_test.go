package xrayprofile

import (
	"encoding/base64"
	"strings"
	"testing"
)

const testUUID = "11111111-2222-3333-4444-555555555555"

func TestParseLink(t *testing.T) {
	vmessPayload := base64.StdEncoding.EncodeToString([]byte(
		`{"v":"2","ps":"VMess WS","add":"vm.example.com","port":"443","id":"` + testUUID +
			`","aid":"0","scy":"auto","net":"ws","type":"none","host":"cdn.example.com","path":"/ws","tls":"tls","sni":"sni.example.com","alpn":"h2,http/1.1","fp":"chrome"}`))
	ssLegacy := "ss://" + base64.StdEncoding.EncodeToString([]byte("aes-256-gcm:secret@ss.example.com:8388")) + "#Legacy"
	ssSIP002 := "ss://" + base64.RawURLEncoding.EncodeToString([]byte("chacha20-ietf-poly1305:p@ss")) + "@ss2.example.com:443/?plugin=obfs-local%3Bobfs%3Dhttp#SIP002"

	tests := []struct {
		name  string
		link  string
		check func(t *testing.T, p *Profile)
	}{
		{
			name: "vless reality grpc",
			link: "vless://" + testUUID + "@de.example.com:443?encryption=none&flow=xtls-rprx-vision&security=reality&sni=www.microsoft.com&fp=chrome&pbk=PUBKEY&sid=ab12&spx=%2F&type=grpc&serviceName=grpc-svc#DE%20Reality",
			check: func(t *testing.T, p *Profile) {
				if p.Name != "DE Reality" || p.Flow != "xtls-rprx-vision" || p.Security != SecurityReality ||
					p.PublicKey != "PUBKEY" || p.ShortID != "ab12" || p.SpiderX != "/" ||
					p.Transport != "grpc" || p.ServiceName != "grpc-svc" || p.SNI != "www.microsoft.com" {
					t.Fatalf("unexpected profile: %+v", p)
				}
			},
		},
		{
			name: "vless ws tls ipv6",
			link: "vless://" + testUUID + "@[2001:db8::1]:8443?type=ws&security=tls&host=cdn.example.com&path=%2Fray&sni=cdn.example.com&alpn=h2%2Chttp%2F1.1#v6",
			check: func(t *testing.T, p *Profile) {
				if p.Address != "2001:db8::1" || p.Port != 8443 || p.Transport != "ws" ||
					p.Host != "cdn.example.com" || p.Path != "/ray" || len(p.ALPN) != 2 {
					t.Fatalf("unexpected profile: %+v", p)
				}
			},
		},
		{
			name: "vless plaintext patt extras",
			link: "vless://" + testUUID + "@plain.example.com:80?type=ws&security=none&path=%2F&cipherSuites=TLS_AES_128_GCM_SHA256&fp=unsafe&allowInsecure=1#plain",
			check: func(t *testing.T, p *Profile) {
				if p.Security != SecurityNone || p.CipherSuites != "TLS_AES_128_GCM_SHA256" ||
					!p.UnsafeFingerprint || !p.AllowInsecure || p.Fingerprint != "" {
					t.Fatalf("unexpected profile: %+v", p)
				}
			},
		},
		{
			name: "vless xhttp unknown param preserved",
			link: "vless://" + testUUID + "@x.example.com:443?type=xhttp&security=tls&mode=stream-one&path=%2Fxh&custom=keepme#xh",
			check: func(t *testing.T, p *Profile) {
				if p.Transport != "xhttp" || p.XhttpMode != "stream-one" || p.Extra["custom"] != "keepme" {
					t.Fatalf("unexpected profile: %+v", p)
				}
			},
		},
		{
			name: "trojan tcp tls",
			link: "trojan://p%40ssword@tr.example.com:443?security=tls&sni=tr.example.com&type=tcp#Trojan%20One",
			check: func(t *testing.T, p *Profile) {
				if p.Password != "p@ssword" || p.Name != "Trojan One" || p.Security != SecurityTLS {
					t.Fatalf("unexpected profile: %+v", p)
				}
			},
		},
		{
			name: "vmess ws tls",
			link: "vmess://" + vmessPayload,
			check: func(t *testing.T, p *Profile) {
				if p.Name != "VMess WS" || p.Address != "vm.example.com" || p.Port != 443 ||
					p.Transport != "ws" || p.Security != SecurityTLS || p.Host != "cdn.example.com" ||
					p.Fingerprint != "chrome" || len(p.ALPN) != 2 {
					t.Fatalf("unexpected profile: %+v", p)
				}
			},
		},
		{
			name: "ss sip002 plugin",
			link: ssSIP002,
			check: func(t *testing.T, p *Profile) {
				if p.Method != "chacha20-ietf-poly1305" || p.Password != "p@ss" ||
					p.Plugin != "obfs-local;obfs=http" || p.Name != "SIP002" {
					t.Fatalf("unexpected profile: %+v", p)
				}
			},
		},
		{
			name: "ss legacy",
			link: ssLegacy,
			check: func(t *testing.T, p *Profile) {
				if p.Method != "aes-256-gcm" || p.Password != "secret" || p.Port != 8388 || p.Name != "Legacy" {
					t.Fatalf("unexpected profile: %+v", p)
				}
			},
		},
		{
			name: "ss plain userinfo",
			link: "ss://aes-128-gcm:plainpw@ss3.example.com:8388#plain",
			check: func(t *testing.T, p *Profile) {
				if p.Method != "aes-128-gcm" || p.Password != "plainpw" {
					t.Fatalf("unexpected profile: %+v", p)
				}
			},
		},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			p, err := ParseLink(tc.link)
			if err != nil {
				t.Fatalf("ParseLink: %v", err)
			}
			if p.ID == "" || p.RawLink != tc.link {
				t.Fatalf("id/rawlink not set: %+v", p)
			}
			tc.check(t, p)
		})
	}
}

func TestParseLinkErrors(t *testing.T) {
	for _, link := range []string{
		"",
		"not-a-link",
		"hysteria2://pw@example.com:443#x",
		"vless://@example.com:443#no-uuid",
		"vless://" + testUUID + "@example.com:notaport#x",
		"vless://" + testUUID + "@example.com:443?security=reality#no-pbk",
		"trojan://@example.com:443#no-pw",
		"vmess://!!!not-base64!!!",
		"vmess://" + base64.StdEncoding.EncodeToString([]byte(`{"add":"x"}`)),
		"ss://@@@",
	} {
		if _, err := ParseLink(link); err == nil {
			t.Errorf("ParseLink(%q) succeeded, want error", link)
		}
	}
}

func TestRoundTrip(t *testing.T) {
	links := []string{
		"vless://" + testUUID + "@de.example.com:443?encryption=none&flow=xtls-rprx-vision&security=reality&sni=www.microsoft.com&fp=chrome&pbk=PUBKEY&sid=ab12&type=tcp#DE",
		"vless://" + testUUID + "@cdn.example.com:8443?type=ws&security=tls&host=cdn.example.com&path=%2Fray&sni=cdn.example.com#WS",
		"trojan://secret@tr.example.com:443?security=tls&sni=tr.example.com#TR",
		"ss://" + base64.RawURLEncoding.EncodeToString([]byte("aes-256-gcm:secret")) + "@ss.example.com:8388#SS",
	}
	for _, link := range links {
		p1, err := ParseLink(link)
		if err != nil {
			t.Fatalf("parse %q: %v", link, err)
		}
		out, err := p1.Link()
		if err != nil {
			t.Fatalf("Link %q: %v", link, err)
		}
		p2, err := ParseLink(out)
		if err != nil {
			t.Fatalf("reparse %q (from %q): %v", out, link, err)
		}
		if p1.Protocol != p2.Protocol || p1.Address != p2.Address || p1.Port != p2.Port ||
			p1.UUID != p2.UUID || p1.Password != p2.Password || p1.Method != p2.Method ||
			p1.Transport != p2.Transport || p1.Security != p2.Security || p1.Name != p2.Name ||
			p1.PublicKey != p2.PublicKey || p1.Flow != p2.Flow || p1.Path != p2.Path {
			t.Errorf("round-trip mismatch:\n first:  %+v\n second: %+v\n link: %s", p1, p2, out)
		}
	}

	// VMess round-trip through its JSON form.
	vmess := "vmess://" + base64.StdEncoding.EncodeToString([]byte(
		`{"v":"2","ps":"VM","add":"vm.example.com","port":"443","id":"`+testUUID+`","aid":"0","scy":"auto","net":"ws","host":"h.example.com","path":"/ws","tls":"tls","sni":"h.example.com"}`))
	p1, err := ParseLink(vmess)
	if err != nil {
		t.Fatal(err)
	}
	out, err := p1.Link()
	if err != nil {
		t.Fatal(err)
	}
	p2, err := ParseLink(out)
	if err != nil {
		t.Fatal(err)
	}
	if p1.Address != p2.Address || p1.UUID != p2.UUID || p1.Transport != p2.Transport || p1.Name != p2.Name {
		t.Errorf("vmess round-trip mismatch: %+v vs %+v", p1, p2)
	}
}

func TestParseSubscription(t *testing.T) {
	plain := strings.Join([]string{
		"# comment",
		"",
		"vless://" + testUUID + "@a.example.com:443?security=tls&sni=a.example.com#A",
		"garbage-line",
		"trojan://pw@b.example.com:443?security=tls#B",
		"hysteria2://pw@c.example.com:443#C",
	}, "\n")

	for name, body := range map[string][]byte{
		"plain":          []byte(plain),
		"base64 std":     []byte(base64.StdEncoding.EncodeToString([]byte(plain))),
		"base64 url raw": []byte(base64.RawURLEncoding.EncodeToString([]byte(plain))),
		"base64 wrapped": []byte(wrap(base64.StdEncoding.EncodeToString([]byte(plain)), 16)),
	} {
		t.Run(name, func(t *testing.T) {
			profiles, errs := ParseSubscription(body)
			if len(profiles) != 2 {
				t.Fatalf("got %d profiles, want 2 (%v)", len(profiles), errs)
			}
			if len(errs) != 2 {
				t.Fatalf("got %d line errors, want 2: %v", len(errs), errs)
			}
			if profiles[0].Name != "A" || profiles[1].Name != "B" {
				t.Fatalf("unexpected profiles: %+v %+v", profiles[0], profiles[1])
			}
		})
	}

	if profiles, errs := ParseSubscription(nil); profiles != nil || errs != nil {
		t.Fatalf("empty subscription: %v %v", profiles, errs)
	}
}

func wrap(s string, n int) string {
	var parts []string
	for len(s) > n {
		parts = append(parts, s[:n])
		s = s[n:]
	}
	return strings.Join(append(parts, s), "\n")
}
