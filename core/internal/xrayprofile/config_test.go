package xrayprofile

import (
	"encoding/json"
	"strings"
	"testing"
)

func mustParse(t *testing.T, link string) *Profile {
	t.Helper()
	p, err := ParseLink(link)
	if err != nil {
		t.Fatalf("ParseLink(%q): %v", link, err)
	}
	return p
}

func buildMap(t *testing.T, p *Profile, opts ConfigOptions) map[string]any {
	t.Helper()
	raw, err := BuildConfig(p, opts)
	if err != nil {
		t.Fatalf("BuildConfig: %v", err)
	}
	var m map[string]any
	if err := json.Unmarshal(raw, &m); err != nil {
		t.Fatalf("config is not JSON: %v\n%s", err, raw)
	}
	return m
}

func proxyOutbound(t *testing.T, cfg map[string]any) map[string]any {
	t.Helper()
	outbounds, ok := cfg["outbounds"].([]any)
	if !ok || len(outbounds) != 3 {
		t.Fatalf("outbounds = %v", cfg["outbounds"])
	}
	proxy, _ := outbounds[0].(map[string]any)
	if proxy["tag"] != "proxy" {
		t.Fatalf("first outbound = %v", proxy)
	}
	if outbounds[1].(map[string]any)["protocol"] != "freedom" ||
		outbounds[2].(map[string]any)["protocol"] != "blackhole" {
		t.Fatalf("direct/block outbounds missing: %v", outbounds)
	}
	return proxy
}

func TestBuildConfigVLESSReality(t *testing.T) {
	p := mustParse(t, "vless://"+testUUID+"@de.example.com:443?flow=xtls-rprx-vision&security=reality&sni=www.microsoft.com&fp=chrome&pbk=PUBKEY&sid=ab12&type=tcp#DE")
	cfg := buildMap(t, p, ConfigOptions{HTTPPort: 10809})

	inbounds := cfg["inbounds"].([]any)
	if len(inbounds) != 2 {
		t.Fatalf("inbounds = %v", inbounds)
	}
	socks := inbounds[0].(map[string]any)
	if socks["protocol"] != "socks" || socks["port"] != float64(10808) || socks["listen"] != "127.0.0.1" {
		t.Fatalf("socks inbound = %v", socks)
	}
	if _, ok := cfg["stats"]; !ok {
		t.Fatal("stats missing")
	}

	proxy := proxyOutbound(t, cfg)
	if proxy["protocol"] != "vless" {
		t.Fatalf("protocol = %v", proxy["protocol"])
	}
	settings := proxy["settings"].(map[string]any)
	user := settings["vnext"].([]any)[0].(map[string]any)["users"].([]any)[0].(map[string]any)
	if user["id"] != testUUID || user["flow"] != "xtls-rprx-vision" || user["encryption"] != "none" {
		t.Fatalf("user = %v", user)
	}
	stream := proxy["streamSettings"].(map[string]any)
	if stream["network"] != "tcp" || stream["security"] != "reality" {
		t.Fatalf("stream = %v", stream)
	}
	reality := stream["realitySettings"].(map[string]any)
	if reality["publicKey"] != "PUBKEY" || reality["shortId"] != "ab12" || reality["serverName"] != "www.microsoft.com" {
		t.Fatalf("realitySettings = %v", reality)
	}
	routing := cfg["routing"].(map[string]any)
	if len(routing["rules"].([]any)) != 0 {
		t.Fatalf("global routing rules = %v", routing["rules"])
	}
}

func TestBuildConfigTransports(t *testing.T) {
	tests := []struct {
		name string
		link string
		key  string
		want map[string]any
	}{
		{
			name: "ws",
			link: "vless://" + testUUID + "@a.example.com:443?type=ws&security=tls&host=cdn.example.com&path=%2Fray&sni=cdn.example.com#A",
			key:  "wsSettings",
			want: map[string]any{"path": "/ray"},
		},
		{
			name: "grpc",
			link: "vless://" + testUUID + "@a.example.com:443?type=grpc&security=tls&serviceName=svc&sni=a.example.com#A",
			key:  "grpcSettings",
			want: map[string]any{"serviceName": "svc"},
		},
		{
			name: "httpupgrade",
			link: "trojan://pw@a.example.com:443?type=httpupgrade&security=tls&host=a.example.com&path=%2Fup&sni=a.example.com#A",
			key:  "httpupgradeSettings",
			want: map[string]any{"path": "/up", "host": "a.example.com"},
		},
		{
			name: "xhttp",
			link: "vless://" + testUUID + "@a.example.com:443?type=xhttp&security=tls&mode=stream-one&path=%2Fxh&sni=a.example.com#A",
			key:  "xhttpSettings",
			want: map[string]any{"path": "/xh", "mode": "stream-one"},
		},
		{
			name: "kcp mtu tti",
			link: "vless://" + testUUID + "@a.example.com:443?type=kcp&seed=myseed&headerType=srtp&mtu=1400&tti=40#A",
			key:  "kcpSettings",
			want: map[string]any{"mtu": float64(1400), "tti": float64(40)},
		},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			cfg := buildMap(t, mustParse(t, tc.link), ConfigOptions{})
			stream := proxyOutbound(t, cfg)["streamSettings"].(map[string]any)
			got, ok := stream[tc.key].(map[string]any)
			if !ok {
				t.Fatalf("streamSettings missing %s: %v", tc.key, stream)
			}
			for k, v := range tc.want {
				if got[k] != v {
					t.Errorf("%s[%s] = %v, want %v", tc.key, k, got[k], v)
				}
			}
		})
	}
}

func TestBuildConfigTLSExtrasAndRouting(t *testing.T) {
	p := mustParse(t, "vless://"+testUUID+"@a.example.com:443?type=ws&security=tls&sni=a.example.com&cipherSuites=TLS_AES_128_GCM_SHA256&allowInsecure=1#A")
	cfg := buildMap(t, p, ConfigOptions{Routing: RoutingBypassLAN, Mux: true, LogLevel: "info"})
	proxy := proxyOutbound(t, cfg)
	tls := proxy["streamSettings"].(map[string]any)["tlsSettings"].(map[string]any)
	if tls["cipherSuites"] != "TLS_AES_128_GCM_SHA256" || tls["allowInsecure"] != true {
		t.Fatalf("tlsSettings = %v", tls)
	}
	if proxy["mux"].(map[string]any)["enabled"] != true {
		t.Fatalf("mux = %v", proxy["mux"])
	}
	rules := cfg["routing"].(map[string]any)["rules"].([]any)
	if len(rules) != 1 || rules[0].(map[string]any)["outboundTag"] != "direct" {
		t.Fatalf("bypass-lan rules = %v", rules)
	}
	if cfg["log"].(map[string]any)["loglevel"] != "info" {
		t.Fatalf("log = %v", cfg["log"])
	}

	cfg = buildMap(t, p, ConfigOptions{Routing: RoutingBypassCNIR})
	rules = cfg["routing"].(map[string]any)["rules"].([]any)
	if len(rules) != 2 {
		t.Fatalf("bypass-cn-ir rules = %v", rules)
	}
}

func TestBuildConfigShadowsocksDeterministic(t *testing.T) {
	p := mustParse(t, "ss://YWVzLTI1Ni1nY206c2VjcmV0@ss.example.com:8388#SS")
	first, err := BuildConfig(p, ConfigOptions{})
	if err != nil {
		t.Fatal(err)
	}
	second, err := BuildConfig(p, ConfigOptions{})
	if err != nil {
		t.Fatal(err)
	}
	if string(first) != string(second) {
		t.Fatal("config output is not deterministic")
	}
	if !strings.Contains(string(first), `"protocol": "shadowsocks"`) ||
		!strings.Contains(string(first), `"method": "aes-256-gcm"`) {
		t.Fatalf("unexpected ss config:\n%s", first)
	}
}

func TestBuildConfigInvalidProfile(t *testing.T) {
	if _, err := BuildConfig(&Profile{Protocol: ProtocolVLESS}, ConfigOptions{}); err == nil {
		t.Fatal("expected error for invalid profile")
	}
}

func TestBuildConfigRoutingNeedsNoGeoFiles(t *testing.T) {
	p := mustParse(t, "vless://"+testUUID+"@a.example.com:443#A")
	for _, mode := range []RoutingMode{RoutingBypassLAN, RoutingBypassCNIR} {
		cfg, err := BuildConfig(p, ConfigOptions{Routing: mode})
		if err != nil {
			t.Fatal(err)
		}
		if strings.Contains(string(cfg), "geoip:") || strings.Contains(string(cfg), "geosite:") {
			t.Fatalf("%s still needs geo files:\n%s", mode, cfg)
		}
	}
	cfg := buildMap(t, p, ConfigOptions{Routing: RoutingBypassCNIR})
	rules := cfg["routing"].(map[string]any)["rules"].([]any)
	domains := rules[0].(map[string]any)["domain"].([]any)
	found := map[string]bool{}
	for _, d := range domains {
		found[d.(string)] = true
	}
	if !found["domain:ir"] || !found["domain:cn"] {
		t.Fatalf("bypass-cn-ir domains = %v", domains)
	}
}

func TestBuildConfigDNSAndSniffingOptions(t *testing.T) {
	p := mustParse(t, "vless://"+testUUID+"@a.example.com:443#A")
	cfg := buildMap(t, p, ConfigOptions{
		DNSServers: []string{"https://dns.example/dns-query"},
		NoSniffing: true,
	})
	servers := cfg["dns"].(map[string]any)["servers"].([]any)
	if len(servers) != 1 || servers[0] != "https://dns.example/dns-query" {
		t.Fatalf("dns servers = %v", servers)
	}
	inbound := cfg["inbounds"].([]any)[0].(map[string]any)
	if _, ok := inbound["sniffing"]; ok {
		t.Fatalf("sniffing should be off: %v", inbound)
	}
	for _, bad := range []string{"", "not a host!", "http://dns.example", "https://", "-bad-.example"} {
		if _, err := BuildConfig(p, ConfigOptions{DNSServers: []string{bad}}); err == nil {
			t.Errorf("DNS %q accepted", bad)
		}
	}
	for _, good := range []string{"1.1.1.1", "dns.google", "https://dns.google/dns-query"} {
		if err := ValidateDNSServer(good); err != nil {
			t.Errorf("DNS %q refused: %v", good, err)
		}
	}
}

func TestBuildConfigAdvancedDNS(t *testing.T) {
	p := mustParse(t, "vless://"+testUUID+"@a.example.com:443#A")
	cfg := buildMap(t, p, ConfigOptions{
		DNSServers:       []string{"https://dns.example/dns-query"},
		DNSDirect:        "9.9.9.9",
		DNSBootstrap:     "8.8.8.8",
		DNSHosts:         map[string]string{"a.example": "1.2.3.4"},
		DNSQueryStrategy: "UseIPv4",
		DNSParallel:      true,
		DNSServeStale:    true,
		Routing:          RoutingBypassCNIR,
	})
	dns := cfg["dns"].(map[string]any)
	servers := dns["servers"].([]any)
	if len(servers) != 3 {
		t.Fatalf("servers = %v", servers)
	}
	direct := servers[1].(map[string]any)
	if direct["address"] != "9.9.9.9" || direct["skipFallback"] != true {
		t.Fatalf("direct = %v", direct)
	}
	boot := servers[2].(map[string]any)
	domains := boot["domains"].([]any)
	if boot["address"] != "8.8.8.8" || domains[0] != "full:dns.example" {
		t.Fatalf("bootstrap = %v", boot)
	}
	if dns["hosts"].(map[string]any)["a.example"] != "1.2.3.4" ||
		dns["queryStrategy"] != "UseIPv4" ||
		dns["enableParallelQuery"] != true || dns["serveStale"] != true {
		t.Fatalf("dns = %v", dns)
	}
	if _, err := BuildConfig(p, ConfigOptions{
		DNSHosts: map[string]string{"a.example": "nope"},
	}); err == nil {
		t.Fatal("bad hosts accepted")
	}
	if _, err := BuildConfig(p, ConfigOptions{
		DNSQueryStrategy: "UseEverything",
	}); err == nil {
		t.Fatal("bad strategy accepted")
	}
}

func TestBuildConfigCoreSettings(t *testing.T) {
	p := mustParse(t, "vless://"+testUUID+"@a.example.com:443?security=tls&sni=a.example.com#A")
	cfg := buildMap(t, p, ConfigOptions{
		Fragment: true, FragmentPackets: "tlshello",
		FragmentLength: "100-200", FragmentInterval: "10-20",
		Mux: true, MuxConcurrency: 8, MuxXudpConcurrency: 16,
		MuxXudpProxyUDP443: "reject",
		SniffDestOverride:  []string{"tls", "fakedns"},
		SniffRouteOnly:     true,
		LogLevel:           "error",
		DomainStrategy:     "IPOnDemand",
	})
	proxy := proxyOutbound(t, cfg)
	mask := proxy["streamSettings"].(map[string]any)["finalmask"].(map[string]any)
	frag := mask["tcp"].([]any)[0].(map[string]any)
	if frag["type"] != "fragment" {
		t.Fatalf("finalmask = %v", mask)
	}
	settings := frag["settings"].(map[string]any)
	if settings["packets"] != "tlshello" ||
		settings["lengths"].([]any)[0] != "100-200" ||
		settings["delays"].([]any)[0] != "10-20" {
		t.Fatalf("fragment settings = %v", settings)
	}
	mux := proxy["mux"].(map[string]any)
	if mux["concurrency"] != float64(8) || mux["xudpConcurrency"] != float64(16) ||
		mux["xudpProxyUDP443"] != "reject" {
		t.Fatalf("mux = %v", mux)
	}
	sniff := cfg["inbounds"].([]any)[0].(map[string]any)["sniffing"].(map[string]any)
	if sniff["routeOnly"] != true || len(sniff["destOverride"].([]any)) != 2 {
		t.Fatalf("sniffing = %v", sniff)
	}
	if cfg["log"].(map[string]any)["loglevel"] != "error" ||
		cfg["routing"].(map[string]any)["domainStrategy"] != "IPOnDemand" {
		t.Fatalf("log/routing = %v / %v", cfg["log"], cfg["routing"])
	}

	// A profile's own finalMask wins over the global fragment.
	own := mustParse(t, "vless://"+testUUID+"@a.example.com:443?security=tls&finalMask=%7B%22udp%22%3A%5B%7B%22type%22%3A%22noise%22%7D%5D%7D#A")
	cfg = buildMap(t, own, ConfigOptions{
		Fragment: true, FragmentPackets: "tlshello",
		FragmentLength: "100-200", FragmentInterval: "10-20",
	})
	mask = proxyOutbound(t, cfg)["streamSettings"].(map[string]any)["finalmask"].(map[string]any)
	if _, ok := mask["tcp"]; ok {
		t.Fatalf("own finalMask must win: %v", mask)
	}

	// Defaults preserve the old config: no fragment, warning log.
	cfg = buildMap(t, p, ConfigOptions{})
	if _, ok := proxyOutbound(t, cfg)["streamSettings"].(map[string]any)["finalmask"]; ok {
		t.Fatal("fragment must be off by default")
	}
	if cfg["log"].(map[string]any)["loglevel"] != "warning" {
		t.Fatalf("log = %v", cfg["log"])
	}

	for _, bad := range []ConfigOptions{
		{Fragment: true, FragmentPackets: "bogus", FragmentLength: "100-200", FragmentInterval: "10-20"},
		{Fragment: true, FragmentPackets: "tlshello", FragmentLength: "200-100", FragmentInterval: "10-20"},
		{Fragment: true, FragmentPackets: "tlshello", FragmentLength: "100-200", FragmentInterval: "x"},
		{MuxConcurrency: 5000},
		{MuxXudpProxyUDP443: "bogus"},
		{SniffDestOverride: []string{"bogus"}},
		{LogLevel: "bogus"},
		{DomainStrategy: "bogus"},
	} {
		if _, err := BuildConfig(p, bad); err == nil {
			t.Errorf("bad core settings accepted: %+v", bad)
		}
	}
}
