package xrayprofile

import "testing"

// Package 4: policy group balancer + observatory per strategy.
func TestBuildConfigPolicyGroup(t *testing.T) {
	a := mustParse(t, "vless://"+testUUID+"@a.example.com:443?security=tls&type=tcp#A")
	b := mustParse(t, "trojan://secret@b.example.com:8443#B")
	for _, strategy := range []string{"leastPing", "leastLoad", "random"} {
		cfg := buildMap(t, a, ConfigOptions{
			PolicyProfiles: []*Profile{a, b},
			PolicyStrategy: strategy,
			Rules: []RoutingRule{{
				Outbound: "proxy", Domain: []string{"domain:example.org"},
			}},
		})
		outbounds := cfg["outbounds"].([]any)
		if len(outbounds) != 4 {
			t.Fatalf("%s: outbounds = %v", strategy, outbounds)
		}
		if outbounds[0].(map[string]any)["tag"] != "proxy-0" ||
			outbounds[1].(map[string]any)["tag"] != "proxy-1" ||
			outbounds[2].(map[string]any)["tag"] != "direct" {
			t.Fatalf("%s: outbound tags = %v", strategy, outbounds)
		}
		routing := cfg["routing"].(map[string]any)
		balancers := routing["balancers"].([]any)
		balancer := balancers[0].(map[string]any)
		if balancer["tag"] != "policy" ||
			balancer["strategy"].(map[string]any)["type"] != strategy {
			t.Fatalf("%s: balancer = %v", strategy, balancer)
		}
		rules := routing["rules"].([]any)
		if rules[0].(map[string]any)["balancerTag"] != "policy" {
			t.Fatalf("%s: proxy rule not on balancer: %v", strategy, rules[0])
		}
		last := rules[len(rules)-1].(map[string]any)
		if last["balancerTag"] != "policy" {
			t.Fatalf("%s: catch-all not on balancer: %v", strategy, last)
		}
		if strategy == "leastLoad" {
			if cfg["burstObservatory"] == nil {
				t.Fatalf("leastLoad: burstObservatory missing")
			}
		} else if cfg["observatory"] == nil {
			t.Fatalf("%s: observatory missing", strategy)
		}
	}
	if _, err := BuildConfig(a, ConfigOptions{
		PolicyProfiles: []*Profile{a, b}, PolicyStrategy: "bogus",
	}); err == nil {
		t.Fatal("bogus strategy accepted")
	}
	// One member is not a group: single proxy shape stays.
	cfg := buildMap(t, a, ConfigOptions{PolicyProfiles: []*Profile{a}})
	proxyOutbound(t, cfg)
	if cfg["observatory"] != nil {
		t.Fatal("single member got an observatory")
	}
}
