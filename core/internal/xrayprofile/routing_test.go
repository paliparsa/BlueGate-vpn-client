package xrayprofile

import (
	"encoding/json"
	"strings"
	"testing"
)

func TestCustomRoutingRules(t *testing.T) {
	p, err := ParseLink("vless://11111111-2222-3333-4444-555555555555@example.com:443?security=tls#t")
	if err != nil {
		t.Fatal(err)
	}
	off := false
	cfg, err := BuildConfig(p, ConfigOptions{
		Routing: RoutingBypassLAN,
		Rules: []RoutingRule{
			{Name: "ads", Outbound: "block", Domain: []string{"domain:ads.example"}},
			{Name: "bank", Outbound: "direct", IP: []string{"203.0.113.0/24"}, Port: "443", Network: "tcp"},
			{Name: "off", Enabled: &off, Outbound: "direct", Domain: []string{"domain:off.example"}},
			{Name: "app", Outbound: "proxy", Process: []string{"Telegram.exe"}, Protocol: []string{"tls"}},
		},
	})
	if err != nil {
		t.Fatal(err)
	}
	var decoded struct {
		Routing struct {
			DomainStrategy string           `json:"domainStrategy"`
			Rules          []map[string]any `json:"rules"`
		} `json:"routing"`
	}
	if err := json.Unmarshal(cfg, &decoded); err != nil {
		t.Fatal(err)
	}
	rules := decoded.Routing.Rules
	// 3 enabled user rules, then the bypass-lan preset rule.
	if len(rules) != 4 {
		t.Fatalf("rules = %d: %s", len(rules), cfg)
	}
	if rules[0]["outboundTag"] != "block" || rules[1]["outboundTag"] != "direct" ||
		rules[2]["outboundTag"] != "proxy" || rules[3]["outboundTag"] != "direct" {
		t.Fatalf("order/tags wrong: %v", rules)
	}
	if rules[1]["port"] != "443" || rules[1]["network"] != "tcp" {
		t.Fatalf("port/network missing: %v", rules[1])
	}
	if decoded.Routing.DomainStrategy != "IPIfNonMatch" {
		t.Fatalf("domainStrategy = %q", decoded.Routing.DomainStrategy)
	}
	if strings.Contains(string(cfg), "off.example") {
		t.Fatal("disabled rule leaked into config")
	}
}

func TestRoutingRuleValidation(t *testing.T) {
	bad := [][]RoutingRule{
		{{Outbound: "nope", Domain: []string{"domain:a.com"}}},
		{{Outbound: "direct"}},
		{{Outbound: "direct", Domain: []string{"geosite:ir"}}},
		{{Outbound: "direct", IP: []string{"geoip:ir"}}},
		{{Outbound: "direct", IP: []string{"999.1.1.1"}}},
		{{Outbound: "direct", Port: "70000"}},
		{{Outbound: "direct", Port: "200-100"}},
		{{Outbound: "direct", Network: "sctp"}},
		{{Outbound: "direct", Protocol: []string{"ssh"}}},
		{{Outbound: "direct", Domain: []string{"regexp:["}}},
	}
	for i, rules := range bad {
		if err := ValidateRoutingRules(rules); err == nil {
			t.Fatalf("case %d accepted: %+v", i, rules)
		}
	}
	good := []RoutingRule{
		{Outbound: "proxy", Domain: []string{"example.com", "full:a.b.com", "keyword:cdn"}},
		{Outbound: "block", Port: "80,443,1000-2000", Network: "udp"},
	}
	if err := ValidateRoutingRules(good); err != nil {
		t.Fatal(err)
	}
}
