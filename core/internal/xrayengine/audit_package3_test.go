package xrayengine

import "testing"

// Audit necessary 6: invalid policy/chain members are errors, never
// a silent fall-back to one outbound.
func TestAuditInvalidPolicyChain(t *testing.T) {
	valid := "vless://11111111-2222-3333-4444-555555555555@a.example.com:443?security=tls#A"
	for name, opts := range map[string]Options{
		"policy bad member": {PolicyLinks: []string{valid, "not-a-link"}},
		"chain bad member":  {ChainLinks: []string{valid, "not-a-link"}},
		"policy one member": {PolicyLinks: []string{valid}},
		"chain one member":  {ChainLinks: []string{valid}},
	} {
		if _, err := opts.ConfigOptions(10808); err == nil {
			t.Fatalf("%s accepted", name)
		}
		var engine Engine
		if err := engine.StartLinkWithOptions(valid, opts); err == nil {
			t.Fatalf("%s started", name)
		}
	}
}

// Audit minor 7: chain stats use the real chain-N tags.
func TestAuditChainStatsTags(t *testing.T) {
	tags := map[string]bool{}
	for _, tag := range statsTags() {
		tags[tag] = true
	}
	if !tags["proxy"] || !tags["chain-0"] || !tags["chain-1"] || tags["chain-"] {
		t.Fatalf("stats tags = %v", statsTags())
	}
}
