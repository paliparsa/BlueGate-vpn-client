package xrayprofile

import "testing"

// Package 7: proxy chain dialerProxy order, first in, last out.
func TestBuildConfigProxyChain(t *testing.T) {
	a := mustParse(t, "vless://"+testUUID+"@a.example.com:443?security=tls&type=tcp#A")
	b := mustParse(t, "trojan://secret@b.example.com:8443#B")
	c := mustParse(t, "socks://user:pass@c.example.com:1080#C")
	cfg := buildMap(t, c, ConfigOptions{ChainProfiles: []*Profile{a, b, c}})
	outbounds := cfg["outbounds"].([]any)
	byTag := map[string]map[string]any{}
	for _, o := range outbounds {
		m := o.(map[string]any)
		byTag[m["tag"].(string)] = m
	}
	// Exit first for routing fallthrough, direct/block present.
	if outbounds[0].(map[string]any)["tag"] != "proxy" ||
		byTag["direct"] == nil || byTag["block"] == nil {
		t.Fatalf("outbounds = %v", outbounds)
	}
	dialer := func(tag string) string {
		ss, _ := byTag[tag]["streamSettings"].(map[string]any)
		sockopt, _ := ss["sockopt"].(map[string]any)
		s, _ := sockopt["dialerProxy"].(string)
		return s
	}
	// proxy (c, exit) -> chain-1 (b) -> chain-0 (a) -> direct dial.
	if dialer("proxy") != "chain-1" || dialer("chain-1") != "chain-0" ||
		dialer("chain-0") != "" {
		t.Fatalf("dialer order proxy=%q chain-1=%q chain-0=%q",
			dialer("proxy"), dialer("chain-1"), dialer("chain-0"))
	}
	if cfg["observatory"] != nil {
		t.Fatal("chain got an observatory")
	}
	// Chain wins over a policy group set at the same time.
	cfg = buildMap(t, b, ConfigOptions{
		ChainProfiles:  []*Profile{a, b},
		PolicyProfiles: []*Profile{a, b},
		PolicyStrategy: "random",
	})
	routing := cfg["routing"].(map[string]any)
	if routing["balancers"] != nil {
		t.Fatal("chain + policy produced a balancer")
	}
	// One member is not a chain and must fail loudly instead of
	// silently becoming a single outbound (audit necessary 6).
	if _, err := BuildConfig(a, ConfigOptions{ChainProfiles: []*Profile{a}}); err == nil {
		t.Fatal("one-member chain accepted")
	}
	if _, err := BuildConfig(a, ConfigOptions{PolicyProfiles: []*Profile{a}}); err == nil {
		t.Fatal("one-member policy group accepted")
	}
}
