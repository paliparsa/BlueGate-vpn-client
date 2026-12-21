package xrayprofile

import "testing"

// A Decoy222 variant keeps its dialMode in sockopt and the global
// fragment finalmask must not split its ClientHello.
func TestDecoy222ConfigSkipsGlobalFragment(t *testing.T) {
	p := mustParse(t, "vless://11111111-2222-3333-4444-555555555555@188.114.99.0:443"+
		"?security=tls&type=ws&host=a.workers.dev&sni=a.workers.dev&path=%2Fws"+
		"&dialMode=Decoy222.auto.chatgpt.com#Direct")
	cfg := buildMap(t, p, ConfigOptions{
		Fragment:         true,
		FragmentPackets:  "tlshello",
		FragmentLength:   "100-200",
		FragmentInterval: "10-20",
	})
	proxy := proxyOutbound(t, cfg)
	stream := proxy["streamSettings"].(map[string]any)
	sockopt := stream["sockopt"].(map[string]any)
	if sockopt["dialMode"] != "Decoy222.auto.chatgpt.com" {
		t.Fatalf("dialMode = %v", sockopt["dialMode"])
	}
	if _, ok := stream["finalmask"]; ok {
		t.Fatalf("global fragment finalmask present with Decoy222: %v", stream["finalmask"])
	}
	settings := proxy["settings"].(map[string]any)
	if settings["address"] != "188.114.99.0" || settings["id"] == "" {
		t.Fatalf("flat settings = %v", settings)
	}
}

// Legacy custom outbounds migrate to the flat settings shape the
// pinned Xray core requires.
func TestLegacyCustomOutboundFlattened(t *testing.T) {
	raw := map[string]any{
		"protocol": "vless",
		"settings": map[string]any{
			"vnext": []any{map[string]any{
				"address": "example.com",
				"port":    float64(443),
				"users": []any{map[string]any{
					"id":         "11111111-2222-3333-4444-555555555555",
					"encryption": "none",
				}},
			}},
		},
	}
	flattenLegacyOutbound(raw)
	settings := raw["settings"].(map[string]any)
	if _, ok := settings["vnext"]; ok {
		t.Fatalf("vnext survived: %v", settings)
	}
	if settings["address"] != "example.com" || settings["id"] == "" {
		t.Fatalf("settings = %v", settings)
	}
}
