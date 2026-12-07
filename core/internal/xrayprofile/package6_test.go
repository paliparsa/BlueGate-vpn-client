package xrayprofile

import (
	"encoding/json"
	"strings"
	"testing"
)

const wgLink = "wireguard://privkey%3D@wg.example.com:51820?publickey=pubkey%3D&presharedkey=psk%3D&address=172.16.0.2%2F32%2Cfd00%3A%3A2%2F128&reserved=1%2C2%2C3&mtu=1408&dns=1.1.1.1#WG%20One"

func TestWireGuardParseLinkConfig(t *testing.T) {
	p, err := ParseLink(wgLink)
	if err != nil {
		t.Fatal(err)
	}
	if p.Protocol != ProtocolWireGuard || p.Password != "privkey=" ||
		p.PublicKey != "pubkey=" || p.WgPresharedKey != "psk=" ||
		p.WgMtu != 1408 || p.WgReserved != "1,2,3" {
		t.Fatalf("parsed %+v", p)
	}
	link, err := p.Link()
	if err != nil {
		t.Fatal(err)
	}
	p2, err := ParseLink(link)
	if err != nil {
		t.Fatal(err)
	}
	if p2.WgInterfaceAddress != p.WgInterfaceAddress || p2.WgDns != "1.1.1.1" {
		t.Fatalf("round trip %+v", p2)
	}
	raw, err := BuildConfig(p, ConfigOptions{})
	if err != nil {
		t.Fatal(err)
	}
	var cfg struct {
		Outbounds []struct {
			Protocol string         `json:"protocol"`
			Settings map[string]any `json:"settings"`
			Stream   any            `json:"streamSettings"`
		} `json:"outbounds"`
	}
	if err := json.Unmarshal(raw, &cfg); err != nil {
		t.Fatal(err)
	}
	ob := cfg.Outbounds[0]
	if ob.Protocol != "wireguard" || ob.Settings["secretKey"] != "privkey=" ||
		ob.Settings["mtu"] != float64(1408) || ob.Stream != nil {
		t.Fatalf("outbound %+v", ob)
	}
	peers := ob.Settings["peers"].([]any)
	peer := peers[0].(map[string]any)
	if peer["endpoint"] != "wg.example.com:51820" || peer["preSharedKey"] != "psk=" {
		t.Fatalf("peer %+v", peer)
	}
	if !strings.Contains(string(raw), `"reserved"`) {
		t.Fatalf("reserved missing: %s", raw)
	}
}

func TestWireGuardDefaultsAndValidation(t *testing.T) {
	p, err := ParseLink("wireguard://priv@10.0.0.1:51820?publickey=pub#x")
	if err != nil {
		t.Fatal(err)
	}
	raw, err := BuildConfig(p, ConfigOptions{})
	if err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(raw), "172.16.0.2/32") ||
		!strings.Contains(string(raw), `"mtu": 1280`) {
		t.Fatalf("defaults missing: %s", raw)
	}
	if _, err := ParseLink("wireguard://priv@10.0.0.1:51820#x"); err == nil {
		t.Fatal("missing publickey accepted")
	}
	if _, err := ParseLink("wireguard://priv@10.0.0.1:51820?publickey=pub&reserved=999#x"); err == nil {
		t.Fatal("bad reserved accepted")
	}
	// Subscription lines carry wireguard like any other scheme.
	profiles, errs := ParseSubscription([]byte(wgLink + "\n"))
	if len(profiles) != 1 || len(errs) != 0 {
		t.Fatalf("subscription %d %v", len(profiles), errs)
	}
}
