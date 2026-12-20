package warp

import (
	"encoding/json"
	"strings"
	"testing"
)

func TestDefaultAetherConfigIsValidAndLockedFieldsAbsent(t *testing.T) {
	cfg := DefaultAetherConfig()
	if err := cfg.Validate(); err != nil {
		t.Fatal(err)
	}
	data, err := json.Marshal(cfg)
	if err != nil {
		t.Fatal(err)
	}
	var fields map[string]json.RawMessage
	if err := json.Unmarshal(data, &fields); err != nil {
		t.Fatal(err)
	}
	if len(fields) != len(AetherConfigFields) {
		t.Fatalf("fields %v, want %v", fields, AetherConfigFields)
	}
	for _, name := range AetherConfigFields {
		if _, ok := fields[name]; !ok {
			t.Errorf("missing field %q in %s", name, data)
		}
	}
	for _, locked := range LockedAetherFields {
		if _, ok := fields[locked]; ok {
			t.Errorf("locked field %q present in %s", locked, data)
		}
	}
	parsed, err := ParseAetherConfig(data)
	if err != nil {
		t.Fatal(err)
	}
	if parsed.Protocol != ProtocolMASQUE || parsed.Scan != ScanTurbo || parsed.ExitLoc != "auto" {
		t.Fatalf("round trip %+v", parsed)
	}
}

func TestParseAetherConfigDefaultsAndNormalization(t *testing.T) {
	cfg, err := ParseAetherConfig([]byte(`{
		"schemaVersion": 1,
		"protocol": " GOOL ",
		"transport": "UDP",
		"placement": "psiphon-first",
		"region": "Europe",
		"exitLoc": "de",
		"advanced": {"psiphonProtocols": ["QUIC", "tls"], "psiphonTimeoutSeconds": 60}
	}`))
	if err != nil {
		t.Fatal(err)
	}
	if cfg.Protocol != ProtocolGool || cfg.Transport != TransportUDP || cfg.Region != "europe" || cfg.ExitLoc != "DE" {
		t.Fatalf("not normalized: %+v", cfg)
	}
	if cfg.Mode != ModeAuto || cfg.Scan != ScanTurbo || cfg.IPVersion != IPVersionAuto {
		t.Fatalf("defaults not applied: %+v", cfg)
	}
	if len(cfg.Advanced.PsiphonProtocols) != 2 || cfg.Advanced.PsiphonProtocols[0] != "quic" {
		t.Fatalf("psiphon protocols %+v", cfg.Advanced.PsiphonProtocols)
	}
}

func TestParseAetherConfigRejects(t *testing.T) {
	cases := map[string]string{
		"missing schemaVersion":  `{"protocol":"masque"}`,
		"wrong schemaVersion":    `{"schemaVersion":2}`,
		"unknown field":          `{"schemaVersion":1,"surprise":true}`,
		"locked bind":            `{"schemaVersion":1,"bind":"127.0.0.1:1"}`,
		"locked helperPath":      `{"schemaVersion":1,"helperPath":"/tmp/x"}`,
		"locked licenseKey":      `{"schemaVersion":1,"licenseKey":"x"}`,
		"nested unknown":         `{"schemaVersion":1,"advanced":{"socksPort":10830}}`,
		"null":                   `{"schemaVersion":1,"protocol":null}`,
		"trailing":               `{"schemaVersion":1} {"schemaVersion":1}`,
		"not object":             `[]`,
		"bad protocol":           `{"schemaVersion":1,"protocol":"tor"}`,
		"wg h2":                  `{"schemaVersion":1,"protocol":"wg","transport":"h2"}`,
		"masque placement":       `{"schemaVersion":1,"protocol":"masque","placement":"psiphon-first"}`,
		"gool placement":         `{"schemaVersion":1,"protocol":"gool","placement":"none"}`,
		"mim placement":          `{"schemaVersion":1,"protocol":"mim","placement":"psiphon-first"}`,
		"masque exitLoc":         `{"schemaVersion":1,"protocol":"masque","exitLoc":"DE"}`,
		"bad exitLoc":            `{"schemaVersion":1,"protocol":"gool","placement":"psiphon-first","exitLoc":"DEU"}`,
		"bad region":             `{"schemaVersion":1,"region":"moon"}`,
		"fast full scan":         `{"schemaVersion":1,"mode":"fast","scan":"full"}`,
		"stable quick scan":      `{"schemaVersion":1,"mode":"stable","scan":"quick"}`,
		"stealth no obfuscation": `{"schemaVersion":1,"mode":"stealth"}`,
		"scan off auto mode":     `{"schemaVersion":1,"scan":"off"}`,
		"dual scan off":          `{"schemaVersion":1,"mode":"manual","scan":"off","ipVersion":"dual"}`,
		"noize profile off":      `{"schemaVersion":1,"obfuscation":{"profile":"off","noize":{"enabled":true,"packets":1,"minBytes":64,"maxBytes":128}}}`,
		"noize disabled values":  `{"schemaVersion":1,"obfuscation":{"profile":"light","noize":{"enabled":false,"packets":1}}}`,
		"noize too many light":   `{"schemaVersion":1,"obfuscation":{"profile":"light","noize":{"enabled":true,"packets":9,"minBytes":64,"maxBytes":128}}}`,
		"noize inverted bytes":   `{"schemaVersion":1,"obfuscation":{"profile":"strong","noize":{"enabled":true,"packets":1,"minBytes":256,"maxBytes":128}}}`,
		"mtu wg too large":       `{"schemaVersion":1,"protocol":"wg","advanced":{"mtu":1500}}`,
		"endpoint masque":        `{"schemaVersion":1,"protocol":"masque","advanced":{"endpointPort":53}}`,
		"psiphon on masque":      `{"schemaVersion":1,"protocol":"masque","advanced":{"psiphonProtocols":["quic"]}}`,
		"psiphon timeout wg":     `{"schemaVersion":1,"protocol":"wg","advanced":{"psiphonTimeoutSeconds":10}}`,
		"psiphon duplicate":      `{"schemaVersion":1,"protocol":"mim","placement":"warp-first","advanced":{"psiphonProtocols":["quic","quic"]}}`,
		"psiphon unknown":        `{"schemaVersion":1,"protocol":"mim","placement":"warp-first","advanced":{"psiphonProtocols":["carrier-pigeon"]}}`,
		"scan concurrency off":   `{"schemaVersion":1,"mode":"manual","scan":"off","advanced":{"scanConcurrency":4}}`,
		"reconnect backoff":      `{"schemaVersion":1,"advanced":{"reconnect":{"enabled":true,"initialBackoffMs":5000,"maxBackoffMs":1000}}}`,
		"handshake too small":    `{"schemaVersion":1,"advanced":{"handshakeTimeoutSeconds":1}}`,
	}
	for name, data := range cases {
		t.Run(name, func(t *testing.T) {
			if _, err := ParseAetherConfig([]byte(data)); err == nil {
				t.Fatalf("accepted %s", data)
			}
		})
	}
}

func TestAetherConfigValidShapes(t *testing.T) {
	for name, data := range map[string]string{
		"wg manual scan off": `{"schemaVersion":1,"protocol":"wg","transport":"udp","mode":"manual","scan":"off","advanced":{"mtu":1280,"endpointPort":51820}}`,
		"wg-over-masque h3":  `{"schemaVersion":1,"protocol":"wg-over-masque","transport":"h3","ipVersion":"ipv6","advanced":{"endpointPort":8443,"mtu":1500}}`,
		"mim stealth":        `{"schemaVersion":1,"protocol":"mim","placement":"warp-first","mode":"stealth","exitLoc":"NL","obfuscation":{"profile":"strong","noize":{"enabled":true,"packets":64,"minBytes":64,"maxBytes":1400,"intervalMs":1000}},"advanced":{"psiphonProtocols":["fronted-meek"]}}`,
		"reconnect disabled": `{"schemaVersion":1,"advanced":{"reconnect":{"enabled":false,"initialBackoffMs":2000,"maxBackoffMs":60000}}}`,
		"gool fast":          `{"schemaVersion":1,"protocol":"gool","placement":"psiphon-first","mode":"fast","scan":"quick","exitLoc":"auto"}`,
	} {
		t.Run(name, func(t *testing.T) {
			cfg, err := ParseAetherConfig([]byte(data))
			if err != nil {
				t.Fatal(err)
			}
			if name == "reconnect disabled" && cfg.Advanced.Reconnect != (Reconnect{}) {
				t.Fatalf("disabled reconnect not normalized: %+v", cfg.Advanced.Reconnect)
			}
		})
	}
}

func TestCapabilityContract(t *testing.T) {
	want := RequiredCapability()
	data, err := json.Marshal(want)
	if err != nil {
		t.Fatal(err)
	}
	got, err := ParseCapability(data)
	if err != nil {
		t.Fatal(err)
	}
	if got.EngineRelease != RequiredEngineRelease || len(got.Protocols) != len(ProtocolOrder) {
		t.Fatalf("capability %+v", got)
	}

	// Windows helper path form is accepted.
	win := want
	win.Helper.RelativePath = "pt/psiphon-tunnel-core.exe"
	if err := win.Validate(); err != nil {
		t.Fatal(err)
	}

	bad := map[string]func(*Capability){
		"release":        func(c *Capability) { c.EngineRelease = "bluegate-v0.0.0" },
		"helper missing": func(c *Capability) { c.Helper.Required = false },
		"helper path":    func(c *Capability) { c.Helper.RelativePath = "psiphon-tunnel-core" },
		"locked field":   func(c *Capability) { c.ConfigFields = append(c.ConfigFields, "bind") },
		"field missing":  func(c *Capability) { c.ConfigFields = c.ConfigFields[:len(c.ConfigFields)-1] },
		"protocol missing": func(c *Capability) {
			c.Protocols = c.Protocols[:len(c.Protocols)-1]
		},
		"protocol extra transport": func(c *Capability) {
			c.Protocols[1].Transports = append(c.Protocols[1].Transports, "h2")
		},
		"exitLoc flag":      func(c *Capability) { c.Protocols[0].SupportsExitLoc = true },
		"baked identity":    func(c *Capability) { c.Psiphon.BakedIdentity = true },
		"baked server list": func(c *Capability) { c.Psiphon.BakedServerList = true },
		"authorized config optional": func(c *Capability) {
			c.Psiphon.AuthorizedConfigRequired = false
		},
		"dynamic c++": func(c *Capability) {
			c.Runtime.StaticCpp = false
			c.Runtime.RequiresLibcxxShared = true
		},
	}
	for name, mutate := range bad {
		t.Run(name, func(t *testing.T) {
			c := RequiredCapability()
			mutate(&c)
			if err := c.Validate(); err == nil {
				t.Fatalf("accepted %+v", c)
			}
		})
	}
	if _, err := ParseCapability([]byte(`{"schemaVersion":1,"surprise":true}`)); err == nil {
		t.Fatal("unknown capability field accepted")
	}
	if !strings.Contains(string(data), RequiredEngineRelease) {
		t.Fatalf("capability JSON %s", data)
	}
}
