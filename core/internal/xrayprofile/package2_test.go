package xrayprofile

import (
	"net/url"
	"strings"
	"testing"
)

func configString(t *testing.T, p *Profile) string {
	t.Helper()
	cfg, err := BuildConfig(p, ConfigOptions{})
	if err != nil {
		t.Fatal(err)
	}
	return string(cfg)
}

func TestH2AndLegacyHTTPTransport(t *testing.T) {
	for _, typ := range []string{"h2", "http"} {
		p := mustParse(t, "vless://"+testUUID+"@a.example.com:443?type="+typ+
			"&host=h1.example.com,h2.example.com&path=%2Fh2#A")
		if p.Transport != "h2" {
			t.Fatalf("type=%s transport = %q", typ, p.Transport)
		}
		cfg := configString(t, p)
		for _, want := range []string{`"network": "h2"`, `"httpSettings"`, `"h1.example.com"`, `"path": "/h2"`} {
			if !strings.Contains(cfg, want) {
				t.Errorf("type=%s config missing %s", typ, want)
			}
		}
	}
}

func TestXdriveConfigMuxAndRoundTrip(t *testing.T) {
	link := "vless://" + testUUID + "@a.example.com:443?type=xdrive&path=folder" +
		"&flow=xtls-rprx-vision-udp443&xdriveService=s3&xdriveSecrets=" +
		url.QueryEscape("ak, sk") + "&xdriveExtra=" +
		url.QueryEscape(`{"s3":{"bucket":"b"},"concurrency":3}`) + "#A"
	p := mustParse(t, link)
	if p.XdriveService != "s3" || p.Path != "folder" {
		t.Fatalf("xdrive fields not parsed: %+v", p)
	}
	again, err := p.Link()
	if err != nil {
		t.Fatal(err)
	}
	p2 := mustParse(t, again)
	if p2.XdriveSecrets != "ak, sk" || !strings.Contains(p2.XdriveExtra, "bucket") ||
		p2.Flow != "xtls-rprx-vision-udp443" {
		t.Fatalf("xdrive round-trip lost fields: %+v", p2)
	}
	cfg := configString(t, p)
	for _, want := range []string{
		`"network": "xdrive"`, `"xdriveSettings"`, `"service": "s3"`,
		`"remoteFolder": "folder"`, `"ak"`, `"sk"`, `"bucket": "b"`,
		`"mux"`, `"concurrency": 8`, `"xudpProxyUDP443": "reject"`,
	} {
		if !strings.Contains(cfg, want) {
			t.Errorf("xdrive config missing %s", want)
		}
	}
	if strings.Contains(cfg, "xtls-rprx-vision") {
		t.Error("xdrive config must omit the VLESS flow")
	}
	// Blank service defaults to google-drive.
	p3 := mustParse(t, "vless://"+testUUID+"@a.example.com:443?type=xdrive#A")
	if cfg := configString(t, p3); !strings.Contains(cfg, `"service": "google-drive"`) {
		t.Error("blank xdrive service must default to google-drive")
	}
}

func TestKcpMasksMtuTtiAndTimeoutRule(t *testing.T) {
	p := mustParse(t, "vless://"+testUUID+"@a.example.com:443?type=kcp"+
		"&headerType=dns&host=ns.example.com&seed=seed1&mtu=1400&tti=40"+
		"&tcpUserTimeout=7000#A")
	if p.KcpMtu != 1400 || p.KcpTti != 40 || p.Host != "ns.example.com" {
		t.Fatalf("kcp fields not parsed: %+v", p)
	}
	cfg := configString(t, p)
	for _, want := range []string{
		`"mtu": 1400`, `"tti": 40`, `"mkcp-legacy"`, `"value": "seed1"`,
		`"header": "dns"`, `"value": "ns.example.com"`,
	} {
		if !strings.Contains(cfg, want) {
			t.Errorf("kcp config missing %s", want)
		}
	}
	if strings.Contains(cfg, "tcpUserTimeout") {
		t.Error("tcpUserTimeout must not apply on kcp")
	}
	again, err := p.Link()
	if err != nil {
		t.Fatal(err)
	}
	if p2 := mustParse(t, again); p2.TCPUserTimeout != 7000 || p2.KcpMtu != 1400 {
		t.Fatalf("hidden kcp values lost: %+v", p2)
	}
	// A valid user finalMask replaces the generated masks.
	p.FinalMask = `{"udp":[{"type":"noise"}]}`
	cfg = configString(t, p)
	if !strings.Contains(cfg, `"noise"`) || strings.Contains(cfg, "mkcp-legacy") {
		t.Error("user finalMask must replace generated kcp masks")
	}
}

func TestXhttpExtraModeAndTimeoutRule(t *testing.T) {
	p := mustParse(t, "vless://"+testUUID+"@a.example.com:443?type=xhttp"+
		"&mode=stream-up&extra="+url.QueryEscape(`{"xmux":{"maxConcurrency":4}}`)+
		"&security=tls&alpn=h3&tcpUserTimeout=7000#A")
	if p.XhttpMode != "stream-up" || !strings.Contains(p.XhttpExtra, "xmux") {
		t.Fatalf("xhttp fields not parsed: %+v", p)
	}
	cfg := configString(t, p)
	for _, want := range []string{`"mode": "stream-up"`, `"extra"`, `"maxConcurrency": 4`} {
		if !strings.Contains(cfg, want) {
			t.Errorf("xhttp config missing %s", want)
		}
	}
	if strings.Contains(cfg, "tcpUserTimeout") {
		t.Error("tcpUserTimeout must not apply on xhttp TLS ALPN h3")
	}
	p.ALPN = []string{"h3", "h2"}
	if cfg := configString(t, p); !strings.Contains(cfg, `"tcpUserTimeout": 7000`) {
		t.Error("tcpUserTimeout must apply when ALPN is not h3 alone")
	}
}

func TestGrpcAuthorityAndModesKeptApart(t *testing.T) {
	p := mustParse(t, "vless://"+testUUID+"@a.example.com:443?type=grpc"+
		"&serviceName=svc&authority=auth.example.com&host=h.example.com"+
		"&mode=multi&xhttpMode=packet-up#A")
	if p.Authority != "auth.example.com" || p.Mode != "multi" || p.XhttpMode != "packet-up" {
		t.Fatalf("grpc fields not parsed: %+v", p)
	}
	cfg := configString(t, p)
	for _, want := range []string{
		`"serviceName": "svc"`, `"authority": "auth.example.com"`,
		`"multiMode": true`, `"idle_timeout": 60`, `"health_check_timeout": 20`,
	} {
		if !strings.Contains(cfg, want) {
			t.Errorf("grpc config missing %s", want)
		}
	}
	again, err := p.Link()
	if err != nil {
		t.Fatal(err)
	}
	if p2 := mustParse(t, again); p2.XhttpMode != "packet-up" || p2.Host != "h.example.com" {
		t.Fatalf("hidden grpc/xhttp values lost: %+v", p2)
	}
}

func TestEchOutboundAndRealityMldsa(t *testing.T) {
	ech := url.QueryEscape(`{"tag":"ech-out","protocol":"freedom","settings":{}}`)
	p := mustParse(t, "vless://"+testUUID+"@a.example.com:443?security=tls"+
		"&ech=ECHDATA&echOutbound="+ech+"#A")
	cfg := configString(t, p)
	for _, want := range []string{`"echSockopt"`, `"dialerProxy": "ech-out"`, `"tag": "ech-out"`} {
		if !strings.Contains(cfg, want) {
			t.Errorf("ech config missing %s", want)
		}
	}
	again, err := p.Link()
	if err != nil {
		t.Fatal(err)
	}
	if p2 := mustParse(t, again); !strings.Contains(p2.EchOutbound, "ech-out") {
		t.Fatalf("echOutbound round-trip lost: %+v", p2)
	}
	r := mustParse(t, "vless://"+testUUID+"@a.example.com:443?security=reality"+
		"&pbk=PUB&sid=ab&spx=%2F&pqv=PQV#A")
	if r.Mldsa65Verify != "PQV" {
		t.Fatalf("mldsa65Verify not parsed: %+v", r)
	}
	if cfg := configString(t, r); !strings.Contains(cfg, `"mldsa65Verify": "PQV"`) {
		t.Error("reality config missing mldsa65Verify")
	}
}

func TestShadowsocksStreamSecurity(t *testing.T) {
	p := &Profile{
		Protocol: ProtocolShadowsocks, Name: "SS", Address: "ss.example.com",
		Port: 443, Method: "plain", Password: "secret",
		Plugin: "obfs-local;obfs=http", Transport: "ws", Path: "/ws",
		Security: SecurityTLS, SNI: "ss.example.com",
	}
	cfg := configString(t, p)
	for _, want := range []string{`"network": "ws"`, `"security": "tls"`, `"serverName": "ss.example.com"`} {
		if !strings.Contains(cfg, want) {
			t.Errorf("ss config missing %s", want)
		}
	}
	link, err := p.Link()
	if err != nil {
		t.Fatal(err)
	}
	p2 := mustParse(t, link)
	if p2.Transport != "ws" || p2.Security != SecurityTLS || p2.Plugin != p.Plugin {
		t.Fatalf("ss round-trip lost stream/plugin: %+v", p2)
	}
}
