package xrayprofile

import (
	"encoding/base64"
	"encoding/json"
	"strings"
	"testing"
)

func outboundTags(cfg map[string]any) map[string]int {
	tags := map[string]int{}
	for _, raw := range cfg["outbounds"].([]any) {
		tags[raw.(map[string]any)["tag"].(string)]++
	}
	return tags
}

// Audit necessary 5: chain routing may reference direct/block.
func TestAuditChainDirectBlock(t *testing.T) {
	a := mustParse(t, "vless://"+testUUID+"@a.example.com:443?security=tls#A")
	b := mustParse(t, "trojan://secret@b.example.com:8443#B")
	cfg := buildMap(t, b, ConfigOptions{
		ChainProfiles: []*Profile{a, b},
		Routing:       RoutingBypassLAN,
		Rules: []RoutingRule{
			{Outbound: "block", Domain: []string{"domain:ads.example"}},
			{Outbound: "direct", Domain: []string{"domain:bank.example"}},
		},
	})
	tags := outboundTags(cfg)
	if tags["proxy"] != 1 || tags["chain-0"] != 1 ||
		tags["direct"] != 1 || tags["block"] != 1 {
		t.Fatalf("chain outbound tags = %v", tags)
	}
}

// Audit necessary 7: SIP002 plugins become real Xray transports;
// unsupported plugins fail instead of connecting without cover.
func TestAuditShadowsocksPlugin(t *testing.T) {
	obfs := mustParse(t, "ss://YWVzLTI1Ni1nY206c2VjcmV0@ss.example.com:8388/?plugin=obfs-local%3Bobfs%3Dhttp%3Bobfs-host%3Dcdn.example.com#SS")
	stream := proxyOutbound(t, buildMap(t, obfs, ConfigOptions{}))["streamSettings"].(map[string]any)
	header := stream["tcpSettings"].(map[string]any)["header"].(map[string]any)
	hosts := header["request"].(map[string]any)["headers"].(map[string]any)["Host"].([]any)
	if stream["network"] != "tcp" || header["type"] != "http" || hosts[0] != "cdn.example.com" {
		t.Fatalf("obfs stream = %v", stream)
	}

	v2ray := mustParse(t, "ss://YWVzLTI1Ni1nY206c2VjcmV0@ss.example.com:443/?plugin=v2ray-plugin%3Bmode%3Dwebsocket%3Bhost%3Dcdn.example.com%3Bpath%3D%2Fws%3Btls#SS")
	stream = proxyOutbound(t, buildMap(t, v2ray, ConfigOptions{}))["streamSettings"].(map[string]any)
	ws := stream["wsSettings"].(map[string]any)
	if stream["network"] != "ws" || stream["security"] != "tls" ||
		ws["path"] != "/ws" || ws["headers"].(map[string]any)["Host"] != "cdn.example.com" {
		t.Fatalf("v2ray-plugin stream = %v", stream)
	}

	for _, plugin := range []string{
		"unknown-plugin", "obfs-local;obfs=tls", "v2ray-plugin;mux",
	} {
		link := "ss://YWVzLTI1Ni1nY206c2VjcmV0@ss.example.com:8388/?plugin=" +
			strings.ReplaceAll(plugin, ";", "%3B") + "#SS"
		if _, err := ParseLink(link); err == nil {
			t.Fatalf("unsupported plugin %q accepted", plugin)
		}
	}
}

// Audit necessary 10: unscoped direct/bootstrap DNS is omitted.
func TestAuditDNSNoPlainFallback(t *testing.T) {
	p := mustParse(t, "vless://"+testUUID+"@a.example.com:443?security=tls#A")
	cfg := buildMap(t, p, ConfigOptions{
		DNSServers: []string{"1.1.1.1"}, DNSDirect: "9.9.9.9",
		DNSBootstrap: "8.8.8.8", Routing: RoutingBypassLAN,
	})
	servers := cfg["dns"].(map[string]any)["servers"].([]any)
	if len(servers) != 1 || servers[0] != "1.1.1.1" {
		t.Fatalf("unscoped DNS leaked into servers: %v", servers)
	}
	cfg = buildMap(t, p, ConfigOptions{
		DNSServers: []string{"1.1.1.1"}, DNSDirect: "9.9.9.9",
		Rules: []RoutingRule{{Outbound: " direct ",
			Domain: []string{" domain:bank.example "}}},
	})
	servers = cfg["dns"].(map[string]any)["servers"].([]any)
	direct := servers[1].(map[string]any)
	if direct["domains"].([]any)[0] != "domain:bank.example" ||
		direct["skipFallback"] != true {
		t.Fatalf("scoped direct DNS = %v", direct)
	}
}

// Audit important 22: Trojan absent security is TLS, explicit none
// stays plain, SOCKS TLS is applied, WireGuard TLS is rejected.
func TestAuditStreamSecurity(t *testing.T) {
	trojan := mustParse(t, "trojan://secret@a.example.com:443#A")
	stream := proxyOutbound(t, buildMap(t, trojan, ConfigOptions{}))["streamSettings"].(map[string]any)
	if stream["security"] != "tls" {
		t.Fatalf("trojan absent security = %v", stream)
	}
	plain := mustParse(t, "trojan://secret@a.example.com:443?security=none#A")
	stream = proxyOutbound(t, buildMap(t, plain, ConfigOptions{}))["streamSettings"].(map[string]any)
	if stream["security"] != "none" {
		t.Fatalf("trojan explicit none = %v", stream)
	}
	link, err := plain.Link()
	if err != nil || !strings.Contains(link, "security=none") {
		t.Fatalf("trojan explicit none round-trip = %q, %v", link, err)
	}

	socks := mustParse(t, "socks://user:pass@a.example.com:1080?security=tls&sni=a.example.com#A")
	stream = proxyOutbound(t, buildMap(t, socks, ConfigOptions{}))["streamSettings"].(map[string]any)
	if stream["security"] != "tls" || stream["tlsSettings"] == nil {
		t.Fatalf("socks TLS dropped: %v", stream)
	}
	if _, err := ParseLink("wireguard://AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=@a.example.com:51820?publickey=BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB%3D&security=tls#A"); err == nil {
		t.Fatal("wireguard TLS accepted")
	}
}

// Audit important 23: routing matchers are trimmed on output.
func TestAuditRoutingSpaces(t *testing.T) {
	p := mustParse(t, "vless://"+testUUID+"@a.example.com:443?security=tls#A")
	cfg := buildMap(t, p, ConfigOptions{Rules: []RoutingRule{{
		Outbound: " direct ", Domain: []string{" domain:bank.example "},
		IP: []string{" 203.0.113.0/24 "}, Port: " 80, 443 ",
		Network: " TCP, UDP ", Protocol: []string{" TLS "},
		Process: []string{" Telegram.exe "},
	}}})
	rule := cfg["routing"].(map[string]any)["rules"].([]any)[0].(map[string]any)
	if rule["outboundTag"] != "direct" ||
		rule["domain"].([]any)[0] != "domain:bank.example" ||
		rule["ip"].([]any)[0] != "203.0.113.0/24" ||
		rule["port"] != "80,443" || rule["network"] != "tcp,udp" ||
		rule["protocol"].([]any)[0] != "tls" ||
		rule["process"].([]any)[0] != "Telegram.exe" {
		t.Fatalf("routing rule not normalized: %v", rule)
	}
}

// Audit minor 6: parser round-trips and deterministic aliases.
func TestAuditParserMinor(t *testing.T) {
	vmessPayload, _ := json.Marshal(map[string]any{
		"v": "2", "ps": "VM", "add": "a.example.com", "port": "443",
		"id": testUUID, "net": "tcp", "tls": "tls", "fp": "unsafe",
		"customField": map[string]any{"keep": true},
	})
	vmessLink := "VMESS://" + base64.StdEncoding.EncodeToString(vmessPayload)
	vmess := mustParse(t, vmessLink)
	if !vmess.UnsafeFingerprint || vmess.Fingerprint != "" {
		t.Fatalf("vmess unsafe fingerprint = %+v", vmess)
	}
	roundTrip, err := vmess.Link()
	if err != nil {
		t.Fatal(err)
	}
	vmess2 := mustParse(t, roundTrip)
	if !vmess2.UnsafeFingerprint ||
		!strings.Contains(string(vmess2.ExtraJSON["customField"]), `"keep":true`) {
		t.Fatalf("vmess round-trip lost unsafe/extra: %+v", vmess2)
	}

	ss := mustParse(t, "SS://YWVzLTI1Ni1nY206c2VjcmV0@ss.example.com:8388#SS")
	if ss.Method != "aes-256-gcm" {
		t.Fatalf("uppercase ss = %+v", ss)
	}
	customJSON := `{"protocol":"freedom","settings":{}}`
	custom := mustParse(t, "CUSTOM://"+base64.RawURLEncoding.EncodeToString([]byte(customJSON))+"#C")
	if custom.Protocol != ProtocolCustom {
		t.Fatalf("uppercase custom = %+v", custom)
	}

	trojan := mustParse(t, "trojan://user:pass@a.example.com:443?security=tls#A")
	if trojan.Password != "user:pass" {
		t.Fatalf("trojan userinfo password dropped: %+v", trojan)
	}
	alias := mustParse(t, "vless://"+testUUID+"@a.example.com:443?security=tls&peer=alias.example&sni=canonical.example&key=alias-seed&seed=canonical-seed&type=kcp#A")
	if alias.SNI != "canonical.example" || alias.Seed != "canonical-seed" {
		t.Fatalf("alias resolution = %+v", alias)
	}
	for _, link := range []string{
		"vless://" + testUUID + "@a.example.com:443?type=kcp&mtu=nope#A",
		"vless://" + testUUID + "@a.example.com:443?type=kcp&tti=nope#A",
		"vless://" + testUUID + "@a.example.com:443?tcpUserTimeout=nope#A",
	} {
		if _, err := ParseLink(link); err == nil {
			t.Fatalf("bad numeric accepted: %s", link)
		}
	}

	socks := mustParse(t, "socks://:onlypass@a.example.com:1080#A")
	proxy := proxyOutbound(t, buildMap(t, socks, ConfigOptions{}))
	user := proxy["settings"].(map[string]any)["servers"].([]any)[0].(map[string]any)["users"].([]any)[0].(map[string]any)
	if user["user"] != "" || user["pass"] != "onlypass" {
		t.Fatalf("password-only socks user = %v", user)
	}
	link, err := socks.Link()
	if err != nil || !strings.Contains(link, ":onlypass@") {
		t.Fatalf("password-only socks round-trip = %q, %v", link, err)
	}
}
