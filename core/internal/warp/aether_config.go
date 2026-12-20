package warp

import (
	"bytes"
	"crypto/sha256"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"slices"
	"strconv"
	"strings"
)

// Schema v2 is the user-level Aether/Psiphon settings contract (package 2).
// Only choices a later pencil UI may edit are present. Locked/internal
// fields (bind, helper path, identity, Psiphon config/IDs/server list,
// upstream, raw flags) are absent and rejected as unknown fields. The
// Psiphon config is core-supplied only (authorized.go): a future
// dedicated config, or the built-in public bootstrap. The engine
// archive itself still carries no baked identity/server list.
const (
	AetherConfigSchemaVersion = 2
	CapabilitySchemaVersion   = 1
	RequiredEngineRelease     = "bluegate-v2.5.0-3"
	HelperName                = "psiphon-tunnel-core"
	HelperRelativeDir         = "pt"
)

// Routes. Psiphon-first (Psiphon -> WARP) is deliberately not offered: the
// chosen Psiphon country would not be the final exit.
const (
	RouteWarp        = "warp"
	RoutePsiphon     = "psiphon"
	RouteWarpPsiphon = "warp-psiphon"
)

// Protocols. Internal names are explicit so an engine update cannot change
// meaning: gool-classic is WG-in-WG (PattNG "GOOL"), gool is the modern
// WG-over-MASQUE.
const (
	ProtocolMASQUE      = "masque"
	ProtocolWG          = "wg"
	ProtocolGoolClassic = "gool-classic"
	ProtocolMim         = "mim"
	ProtocolGool        = "gool" // WG-over-MASQUE
)

var ProtocolOrder = []string{ProtocolMASQUE, ProtocolWG, ProtocolGoolClassic, ProtocolMim, ProtocolGool}

const (
	TransportH2  = "h2"
	TransportH3  = "h3"
	TransportUDP = "udp"

	ScanTurbo    = "turbo"
	ScanBalanced = "balanced"
	ScanThorough = "thorough"
	ScanVerified = "verified"
	ScanIronclad = "ironclad"

	IPVersionIPv4 = "v4"
	IPVersionIPv6 = "v6"
	IPVersionBoth = "both"

	ObfuscationAuto       = "auto"
	ObfuscationOff        = "off"
	ObfuscationLight      = "light"
	ObfuscationFirewall   = "firewall"
	ObfuscationBalanced   = "balanced"
	ObfuscationGFW        = "gfw"
	ObfuscationAggressive = "aggressive"

	PsiphonAuto   = "auto"
	PsiphonCDN    = "cdn"
	PsiphonDirect = "direct"

	ECHAuto   = "auto"
	ECHOff    = "off"
	NAT64Auto = "auto"
	NAT64Off  = "off"
)

var (
	aetherRoutes    = []string{RouteWarp, RoutePsiphon, RouteWarpPsiphon}
	aetherScans     = []string{ScanTurbo, ScanBalanced, ScanThorough, ScanVerified, ScanIronclad}
	aetherIPVers    = []string{IPVersionIPv4, IPVersionIPv6, IPVersionBoth}
	obfuscationProf = []string{ObfuscationAuto, ObfuscationOff, ObfuscationLight, ObfuscationFirewall, ObfuscationBalanced, ObfuscationGFW, ObfuscationAggressive}
	// CDN sets are the built-in FrontedMeek edge lists the pinned engine
	// passes through; only these names may be selected.
	CDNSets    = []string{"cloudflare", "fastly", "akamai", "azure", "google"}
	SNIPresets = []string{"auto", "www.cloudflare.com", "consumer-masque.cloudflareclient.com"}
)

// AetherConfigFields is the schema-v1 field list the pinned engine archive's
// capability.json declares; it stays the capability contract even though
// user settings are schema v2 now.
var AetherConfigFields = []string{
	"schemaVersion", "protocol", "transport", "placement", "region", "mode",
	"scan", "obfuscation", "ipVersion", "exitLoc", "advanced",
}

var LockedAetherFields = []string{
	"bind", "listen", "socksPort", "helperPath", "executablePath",
	"identityPath", "psiphonConfigPath", "upstreamProxy", "licenseKey",
	"serverList", "credentials", "psiphonIdentity", "propagationChannelId",
	"sponsorId", "psiphonServerList", "authorizedConfig", "tactics",
	"handshakeVia", "rawFlags",
}

// CommonSettings apply to every protocol.
type CommonSettings struct {
	Scan                  string   `json:"scan"`
	Obfuscation           string   `json:"obfuscation"`
	IPVersion             string   `json:"ipVersion"`
	DNS                   []string `json:"dns"`     // resolver IPs inside the tunnel; empty = engine default
	ExitLoc               string   `json:"exitLoc"` // WARP exit filter: auto or CC
	QuickReconnect        bool     `json:"quickReconnect"`
	ReconnectDelaySeconds int      `json:"reconnectDelaySeconds"` // 0 = engine default
}

// ProtocolSettings is one protocol's pencil settings. Fields a protocol
// does not support must stay at their zero/default value (validated), so
// the UI can never show a fake setting.
type ProtocolSettings struct {
	Transport        string `json:"transport"`
	Endpoint         string `json:"endpoint"`      // masque/wg: IP:port, empty = auto
	OuterEndpoint    string `json:"outerEndpoint"` // double-layer protocols
	InnerEndpoint    string `json:"innerEndpoint"`
	SNI              string `json:"sni"`
	Fragment         bool   `json:"fragment"`
	FragmentSize     int    `json:"fragmentSize"`    // 0 = engine default
	FragmentDelayMs  int    `json:"fragmentDelayMs"` // 0 = engine default
	ECH              string `json:"ech"`             // auto | off
	Opener           string `json:"opener"`          // auto | stun | quic-v2 | off (h3 only)
	KeepaliveSeconds int    `json:"keepaliveSeconds"`
	NAT64            string `json:"nat64"` // gool only: auto | off | CC list
}

// PsiphonSettings are the pencil settings for the Psiphon leg. No tactics
// toggle exists: the pinned engine has no such independent switch.
type PsiphonSettings struct {
	Connection          string   `json:"connection"` // auto | cdn | direct
	CDNSets             []string `json:"cdnSets"`
	ReadyTimeoutSeconds int      `json:"readyTimeoutSeconds"`
}

// MarshalJSON keeps empty slices as [] (never null), including the zero
// value used to redact Aether settings from browser sessions. Settings
// round-trips must not produce JSON the strict decoder then rejects.
func (c CommonSettings) MarshalJSON() ([]byte, error) {
	type alias CommonSettings
	out := alias(c)
	if out.DNS == nil {
		out.DNS = []string{}
	}
	return json.Marshal(out)
}

func (c PsiphonSettings) MarshalJSON() ([]byte, error) {
	type alias PsiphonSettings
	out := alias(c)
	if out.CDNSets == nil {
		out.CDNSets = []string{}
	}
	return json.Marshal(out)
}

// AetherConfig is schema v2.
type AetherConfig struct {
	SchemaVersion int              `json:"schemaVersion"`
	Route         string           `json:"route"`
	Protocol      string           `json:"protocol"`
	PsiphonRegion string           `json:"psiphonRegion"` // auto or CC
	Common        CommonSettings   `json:"common"`
	Masque        ProtocolSettings `json:"masque"`
	WG            ProtocolSettings `json:"wg"`
	GoolClassic   ProtocolSettings `json:"goolClassic"`
	Mim           ProtocolSettings `json:"mim"`
	Gool          ProtocolSettings `json:"gool"`
	Psiphon       PsiphonSettings  `json:"psiphon"`
}

func defaultProtocolSettings(protocol string) ProtocolSettings {
	switch protocol {
	case ProtocolMASQUE, ProtocolMim, ProtocolGool:
		return ProtocolSettings{Transport: TransportH2, SNI: "auto", ECH: ECHOff, Opener: "auto", NAT64: NAT64Auto}
	default:
		return ProtocolSettings{Transport: TransportUDP, ECH: ECHOff, NAT64: NAT64Auto}
	}
}

// DefaultPresetName is the internal name of the hidden default preset.
// It is never rendered as a copyable/shareable config or link.
const DefaultPresetName = "FASTEST! (Psiphon)"

// DefaultAetherConfig is the hidden default preset: WARP+Psiphon over
// MASQUE/h2 with the owner's chosen endpoint, balanced scan, IPv4,
// Psiphon direct, the cloudflare CDN set retained for auto/cdn, and
// region RO. No aether:// link is constructed anywhere.
func DefaultAetherConfig() AetherConfig {
	masque := defaultProtocolSettings(ProtocolMASQUE)
	masque.Transport = TransportH2
	masque.Endpoint = "162.159.198.60:500"
	return AetherConfig{
		SchemaVersion: AetherConfigSchemaVersion,
		Route:         RouteWarpPsiphon,
		Protocol:      ProtocolMASQUE,
		PsiphonRegion: "RO",
		Common: CommonSettings{
			Scan: ScanBalanced, Obfuscation: ObfuscationAuto, IPVersion: IPVersionIPv4,
			DNS: []string{}, ExitLoc: "auto", QuickReconnect: true,
		},
		Masque: masque, WG: defaultProtocolSettings(ProtocolWG),
		GoolClassic: defaultProtocolSettings(ProtocolGoolClassic), Mim: defaultProtocolSettings(ProtocolMim),
		Gool:    defaultProtocolSettings(ProtocolGool),
		Psiphon: PsiphonSettings{Connection: PsiphonDirect, CDNSets: []string{"cloudflare"}, ReadyTimeoutSeconds: 180},
	}
}

// RedactedAetherConfig is a valid, non-sensitive placeholder for browser
// settings views. It deliberately does not reveal the hidden default
// preset endpoint/region; browser merges preserve stored Aether settings.
func RedactedAetherConfig() AetherConfig {
	cfg := DefaultAetherConfig()
	cfg.Route = RouteWarp
	cfg.PsiphonRegion = "auto"
	cfg.Masque.Endpoint = ""
	cfg.Psiphon.CDNSets = []string{}
	return cfg
}

// Settings returns the selected protocol's settings.
func (c AetherConfig) Settings() ProtocolSettings {
	switch c.Protocol {
	case ProtocolWG:
		return c.WG
	case ProtocolGoolClassic:
		return c.GoolClassic
	case ProtocolMim:
		return c.Mim
	case ProtocolGool:
		return c.Gool
	default:
		return c.Masque
	}
}

// ResetProtocol restores one protocol's pencil settings to defaults.
func (c *AetherConfig) ResetProtocol(protocol string) {
	d := defaultProtocolSettings(protocol)
	switch protocol {
	case ProtocolWG:
		c.WG = d
	case ProtocolGoolClassic:
		c.GoolClassic = d
	case ProtocolMim:
		c.Mim = d
	case ProtocolGool:
		c.Gool = d
	default:
		c.Masque = d
	}
}

// ResetAll restores every pencil setting, keeping route/protocol/region.
func (c *AetherConfig) ResetAll() {
	route, protocol, region := c.Route, c.Protocol, c.PsiphonRegion
	*c = DefaultAetherConfig()
	c.Route, c.Protocol, c.PsiphonRegion = route, protocol, region
}

// UsesPsiphon reports whether the route runs the helper.
func (c AetherConfig) UsesPsiphon() bool { return c.Route != RouteWarp }

// ParseAetherConfig strictly parses schema v2, migrating schema v1.
func ParseAetherConfig(data []byte) (AetherConfig, error) {
	if err := rejectNullsAndTrailing(data); err != nil {
		return AetherConfig{}, err
	}
	var present map[string]json.RawMessage
	if err := json.Unmarshal(data, &present); err != nil {
		return AetherConfig{}, fmt.Errorf("aether config: %w", err)
	}
	raw, ok := present["schemaVersion"]
	if !ok {
		return AetherConfig{}, errors.New("aether config: schemaVersion is required")
	}
	var version int
	if err := json.Unmarshal(raw, &version); err != nil {
		return AetherConfig{}, errors.New("aether config: schemaVersion must be a number")
	}
	if version == 0 {
		// Older browser-redacted settings serialized AetherConfig{}.
		// Accept only that all-zero placeholder, never a partial config.
		var zero AetherConfig
		type alias AetherConfig
		dec := json.NewDecoder(bytes.NewReader(data))
		dec.DisallowUnknownFields()
		if err := dec.Decode((*alias)(&zero)); err != nil {
			return AetherConfig{}, fmt.Errorf("aether config: %w", err)
		}
		got, _ := json.Marshal(zero)
		want, _ := json.Marshal(AetherConfig{})
		if !bytes.Equal(got, want) {
			return AetherConfig{}, errors.New("aether config: schemaVersion 0 is not supported (want 2)")
		}
		return RedactedAetherConfig(), nil
	}
	if version == 1 {
		return migrateV1(data)
	}
	if version != AetherConfigSchemaVersion {
		return AetherConfig{}, fmt.Errorf("aether config: schemaVersion %d is not supported (want %d)", version, AetherConfigSchemaVersion)
	}
	type alias AetherConfig
	decoded := alias(DefaultAetherConfig())
	dec := json.NewDecoder(bytes.NewReader(data))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&decoded); err != nil {
		return AetherConfig{}, fmt.Errorf("aether config: %w", err)
	}
	return AetherConfig(decoded).Normalize()
}

func (c *AetherConfig) UnmarshalJSON(data []byte) error {
	if string(bytes.TrimSpace(data)) == "null" {
		return errors.New("aether config: null is not a config")
	}
	var present map[string]json.RawMessage
	if err := json.Unmarshal(data, &present); err != nil {
		return fmt.Errorf("aether config: %w", err)
	}
	if _, ok := present["schemaVersion"]; !ok {
		present["schemaVersion"] = json.RawMessage("1")
		var err error
		if data, err = json.Marshal(present); err != nil {
			return err
		}
	}
	parsed, err := ParseAetherConfig(data)
	if err != nil {
		return err
	}
	*c = parsed
	return nil
}

// migrateV1 converts the package-1 schema. Continent region is dropped
// (Psiphon needs a country); psiphon-first is rejected, not silently
// turned into another route.
func migrateV1(data []byte) (AetherConfig, error) {
	var v1 struct {
		Protocol    string `json:"protocol"`
		Transport   string `json:"transport"`
		Placement   string `json:"placement"`
		Mode        string `json:"mode"`
		Scan        string `json:"scan"`
		Obfuscation struct {
			Profile string `json:"profile"`
		} `json:"obfuscation"`
		IPVersion string `json:"ipVersion"`
		ExitLoc   string `json:"exitLoc"`
		Advanced  struct {
			KeepaliveSeconds      int `json:"keepaliveSeconds"`
			PsiphonTimeoutSeconds int `json:"psiphonTimeoutSeconds"`
		} `json:"advanced"`
	}
	// Unknown v1 fields are tolerated only if they were v1 fields; locked
	// fields still fail via the strict check below.
	var present map[string]json.RawMessage
	_ = json.Unmarshal(data, &present)
	for k := range present {
		if slices.Contains(LockedAetherFields, k) {
			return AetherConfig{}, fmt.Errorf("aether config: locked field %q is not allowed", k)
		}
		if !slices.Contains(AetherConfigFields, k) {
			return AetherConfig{}, fmt.Errorf("aether config: unknown field %q", k)
		}
	}
	if err := json.Unmarshal(data, &v1); err != nil {
		return AetherConfig{}, fmt.Errorf("aether config: %w", err)
	}
	out := DefaultAetherConfig()
	out.PsiphonRegion = "auto" // v1 continent region is dropped, not RO
	switch lower(v1.Placement) {
	case "", "none":
		out.Route = RouteWarp
	case "warp-first":
		out.Route = RouteWarpPsiphon
	case "psiphon-only":
		out.Route = RoutePsiphon
	case "psiphon-first":
		return AetherConfig{}, errors.New("aether config: placement psiphon-first is not offered; choose warp, psiphon, or warp-psiphon")
	default:
		return AetherConfig{}, fmt.Errorf("aether config: placement %q is not valid", v1.Placement)
	}
	if p := lower(v1.Protocol); p != "" {
		out.Protocol = p
	}
	if s := lower(v1.Scan); s != "" {
		out.Common.Scan = s
	}
	if o := lower(v1.Obfuscation.Profile); o != "" {
		out.Common.Obfuscation = o
	}
	if ip := lower(v1.IPVersion); ip != "" {
		out.Common.IPVersion = ip
	}
	if e := strings.TrimSpace(v1.ExitLoc); e != "" {
		out.Common.ExitLoc = e
	}
	if m := lower(v1.Mode); m != "" {
		out.Psiphon.Connection = m
	}
	if v1.Advanced.PsiphonTimeoutSeconds > 0 {
		out.Psiphon.ReadyTimeoutSeconds = v1.Advanced.PsiphonTimeoutSeconds
	}
	if t := lower(v1.Transport); t == TransportH2 || t == TransportH3 {
		switch out.Protocol {
		case ProtocolMASQUE:
			out.Masque.Transport = t
		case ProtocolMim:
			out.Mim.Transport = t
		case ProtocolGool:
			out.Gool.Transport = t
		}
	}
	if v1.Advanced.KeepaliveSeconds > 0 {
		out.WG.KeepaliveSeconds = v1.Advanced.KeepaliveSeconds
		out.GoolClassic.KeepaliveSeconds = v1.Advanced.KeepaliveSeconds
		out.Gool.KeepaliveSeconds = v1.Advanced.KeepaliveSeconds
	}
	return out.Normalize()
}

func validCountry(s string) bool {
	return len(s) == 2 && isUpperAZ(s[0]) && isUpperAZ(s[1])
}

func normalizeCountry(s string) string {
	s = strings.TrimSpace(s)
	if strings.EqualFold(s, "auto") || s == "" {
		return "auto"
	}
	return strings.ToUpper(s)
}

func validEndpoint(s string) bool {
	if s == "" {
		return true
	}
	host, port, err := net.SplitHostPort(s)
	if err != nil || net.ParseIP(host) == nil {
		return false
	}
	p, err := strconv.Atoi(port)
	return err == nil && p >= 1 && p <= 65535
}

func validHostname(s string) bool {
	if len(s) == 0 || len(s) > 253 || strings.ContainsAny(s, " /\\:@_") {
		return false
	}
	for _, label := range strings.Split(s, ".") {
		if label == "" || len(label) > 63 || label[0] == '-' || label[len(label)-1] == '-' {
			return false
		}
		for _, r := range label {
			if !(r >= 'a' && r <= 'z' || r >= '0' && r <= '9' || r == '-') {
				return false
			}
		}
	}
	return strings.Contains(s, ".")
}

// Normalize canonicalizes and validates every field and dependency.
func (c AetherConfig) Normalize() (AetherConfig, error) {
	out := c
	out.Route, out.Protocol = lower(out.Route), lower(out.Protocol)
	out.PsiphonRegion = normalizeCountry(out.PsiphonRegion)
	out.Common.Scan, out.Common.Obfuscation, out.Common.IPVersion = lower(out.Common.Scan), lower(out.Common.Obfuscation), lower(out.Common.IPVersion)
	out.Common.ExitLoc = normalizeCountry(out.Common.ExitLoc)
	out.Psiphon.Connection = lower(out.Psiphon.Connection)
	if out.Common.DNS == nil {
		out.Common.DNS = []string{}
	}
	if out.Psiphon.CDNSets == nil {
		out.Psiphon.CDNSets = []string{}
	}
	for i := range out.Psiphon.CDNSets {
		out.Psiphon.CDNSets[i] = lower(out.Psiphon.CDNSets[i])
	}

	if out.SchemaVersion != AetherConfigSchemaVersion {
		return AetherConfig{}, fmt.Errorf("aether config: schemaVersion %d is not supported (want %d)", out.SchemaVersion, AetherConfigSchemaVersion)
	}
	if !slices.Contains(aetherRoutes, out.Route) {
		return AetherConfig{}, fmt.Errorf("aether config: route %q is not one of %s", out.Route, strings.Join(aetherRoutes, ", "))
	}
	if !slices.Contains(ProtocolOrder, out.Protocol) {
		return AetherConfig{}, fmt.Errorf("aether config: protocol %q is not one of %s", out.Protocol, strings.Join(ProtocolOrder, ", "))
	}
	if out.PsiphonRegion != "auto" && !validCountry(out.PsiphonRegion) {
		return AetherConfig{}, fmt.Errorf("aether config: psiphonRegion %q is not \"auto\" or a two-letter country code", out.PsiphonRegion)
	}
	if !slices.Contains(aetherScans, out.Common.Scan) {
		return AetherConfig{}, fmt.Errorf("aether config: common.scan %q is not valid", out.Common.Scan)
	}
	if !slices.Contains(obfuscationProf, out.Common.Obfuscation) {
		return AetherConfig{}, fmt.Errorf("aether config: common.obfuscation %q is not valid", out.Common.Obfuscation)
	}
	if !slices.Contains(aetherIPVers, out.Common.IPVersion) {
		return AetherConfig{}, fmt.Errorf("aether config: common.ipVersion %q is not valid", out.Common.IPVersion)
	}
	if out.Common.ExitLoc != "auto" && !validCountry(out.Common.ExitLoc) {
		return AetherConfig{}, fmt.Errorf("aether config: common.exitLoc %q is not \"auto\" or a country code", out.Common.ExitLoc)
	}
	if len(out.Common.DNS) > 4 {
		return AetherConfig{}, errors.New("aether config: common.dns lists more than 4 resolvers")
	}
	for _, d := range out.Common.DNS {
		if net.ParseIP(strings.TrimSpace(d)) == nil {
			return AetherConfig{}, fmt.Errorf("aether config: common.dns entry %q is not an IP address", d)
		}
	}
	if out.Common.ReconnectDelaySeconds < 0 || out.Common.ReconnectDelaySeconds > 120 {
		return AetherConfig{}, errors.New("aether config: common.reconnectDelaySeconds is outside 0..120")
	}
	for _, p := range ProtocolOrder {
		s, err := normalizeProtocolSettings(p, out.settingsFor(p))
		if err != nil {
			return AetherConfig{}, err
		}
		out.setSettings(p, s)
	}
	if !slices.Contains([]string{PsiphonAuto, PsiphonCDN, PsiphonDirect}, out.Psiphon.Connection) {
		return AetherConfig{}, fmt.Errorf("aether config: psiphon.connection %q is not auto, cdn, or direct", out.Psiphon.Connection)
	}
	// CDN sets may be retained while direct (the hidden default does);
	// launch ignores them unless the connection is auto/cdn.
	seen := map[string]bool{}
	for _, s := range out.Psiphon.CDNSets {
		if !slices.Contains(CDNSets, s) {
			return AetherConfig{}, fmt.Errorf("aether config: psiphon.cdnSets entry %q is not one of %s", s, strings.Join(CDNSets, ", "))
		}
		if seen[s] {
			return AetherConfig{}, fmt.Errorf("aether config: psiphon.cdnSets lists %q twice", s)
		}
		seen[s] = true
	}
	if out.Psiphon.ReadyTimeoutSeconds < 10 || out.Psiphon.ReadyTimeoutSeconds > 600 {
		return AetherConfig{}, errors.New("aether config: psiphon.readyTimeoutSeconds is outside 10..600")
	}
	return out, nil
}

func (c AetherConfig) settingsFor(protocol string) ProtocolSettings {
	switch protocol {
	case ProtocolWG:
		return c.WG
	case ProtocolGoolClassic:
		return c.GoolClassic
	case ProtocolMim:
		return c.Mim
	case ProtocolGool:
		return c.Gool
	default:
		return c.Masque
	}
}

func (c *AetherConfig) setSettings(protocol string, s ProtocolSettings) {
	switch protocol {
	case ProtocolWG:
		c.WG = s
	case ProtocolGoolClassic:
		c.GoolClassic = s
	case ProtocolMim:
		c.Mim = s
	case ProtocolGool:
		c.Gool = s
	default:
		c.Masque = s
	}
}

func normalizeProtocolSettings(protocol string, s ProtocolSettings) (ProtocolSettings, error) {
	masqueLayer := protocol == ProtocolMASQUE || protocol == ProtocolMim || protocol == ProtocolGool
	double := protocol == ProtocolGoolClassic || protocol == ProtocolMim || protocol == ProtocolGool
	s.Transport, s.SNI, s.ECH, s.Opener = lower(s.Transport), lower(s.SNI), lower(s.ECH), lower(s.Opener)
	s.Endpoint, s.OuterEndpoint, s.InnerEndpoint = strings.TrimSpace(s.Endpoint), strings.TrimSpace(s.OuterEndpoint), strings.TrimSpace(s.InnerEndpoint)
	if s.ECH == "" {
		s.ECH = ECHOff
	}
	if s.NAT64 == "" {
		s.NAT64 = NAT64Auto
	}
	s.NAT64 = lower(s.NAT64)
	if masqueLayer {
		if s.Transport != TransportH2 && s.Transport != TransportH3 {
			return s, fmt.Errorf("aether config: %s.transport %q is not h2 or h3", protocol, s.Transport)
		}
		if s.SNI == "" {
			s.SNI = "auto"
		}
		if !slices.Contains(SNIPresets, s.SNI) && !validHostname(s.SNI) {
			return s, fmt.Errorf("aether config: %s.sni %q is not a preset or valid hostname", protocol, s.SNI)
		}
		if s.ECH != ECHAuto && s.ECH != ECHOff {
			return s, fmt.Errorf("aether config: %s.ech %q is not auto or off", protocol, s.ECH)
		}
		if s.Opener == "" {
			s.Opener = "auto"
		}
		if !slices.Contains([]string{"auto", "stun", "quic-v2", "off"}, s.Opener) {
			return s, fmt.Errorf("aether config: %s.opener %q is not valid", protocol, s.Opener)
		}
		if s.Transport == TransportH2 && s.Opener != "auto" {
			return s, fmt.Errorf("aether config: %s.opener applies only on h3", protocol)
		}
		if s.Fragment && s.Transport != TransportH2 {
			return s, fmt.Errorf("aether config: %s.fragment applies only on h2", protocol)
		}
	} else {
		if s.Transport != TransportUDP {
			return s, fmt.Errorf("aether config: %s.transport must be udp", protocol)
		}
		if s.SNI != "" || s.Fragment || s.FragmentSize != 0 || s.FragmentDelayMs != 0 || s.ECH != ECHOff || (s.Opener != "" && s.Opener != "auto") {
			return s, fmt.Errorf("aether config: %s has no MASQUE layer; sni/fragment/ech/opener do not apply", protocol)
		}
		s.Opener = "auto"
	}
	if s.FragmentSize < 0 || s.FragmentSize > 512 || s.FragmentDelayMs < 0 || s.FragmentDelayMs > 1000 {
		return s, fmt.Errorf("aether config: %s fragment size/delay out of range", protocol)
	}
	if !s.Fragment && (s.FragmentSize != 0 || s.FragmentDelayMs != 0) {
		return s, fmt.Errorf("aether config: %s fragment size/delay need fragment on", protocol)
	}
	if double {
		if s.Endpoint != "" {
			return s, fmt.Errorf("aether config: %s uses outer/inner endpoints, not endpoint", protocol)
		}
		if !validEndpoint(s.OuterEndpoint) || !validEndpoint(s.InnerEndpoint) {
			return s, fmt.Errorf("aether config: %s outer/inner endpoint is not IP:port", protocol)
		}
		if s.OuterEndpoint != "" && s.OuterEndpoint == s.InnerEndpoint {
			return s, fmt.Errorf("aether config: %s outer and inner endpoints must differ", protocol)
		}
	} else {
		if s.OuterEndpoint != "" || s.InnerEndpoint != "" {
			return s, fmt.Errorf("aether config: %s uses endpoint, not outer/inner", protocol)
		}
		if !validEndpoint(s.Endpoint) {
			return s, fmt.Errorf("aether config: %s.endpoint is not IP:port", protocol)
		}
	}
	if protocol == ProtocolMASQUE && s.KeepaliveSeconds != 0 {
		return s, errors.New("aether config: masque has no WireGuard keepalive")
	}
	if s.KeepaliveSeconds < 0 || s.KeepaliveSeconds > 120 {
		return s, fmt.Errorf("aether config: %s.keepaliveSeconds is outside 0..120", protocol)
	}
	if protocol != ProtocolGool && s.NAT64 != NAT64Auto {
		return s, fmt.Errorf("aether config: %s.nat64 applies only to gool (WG-over-MASQUE)", protocol)
	}
	if protocol == ProtocolGool && s.NAT64 != NAT64Auto && s.NAT64 != NAT64Off {
		for _, cc := range strings.Split(s.NAT64, ",") {
			if !validCountry(strings.ToUpper(strings.TrimSpace(cc))) {
				return s, fmt.Errorf("aether config: gool.nat64 %q is not auto, off, or a country list", s.NAT64)
			}
		}
		s.NAT64 = strings.ToUpper(s.NAT64)
	}
	return s, nil
}

func (c AetherConfig) Validate() error {
	_, err := c.Normalize()
	return err
}

// IdentityHash is a stable hash of the normalized settings (status only).
func (c AetherConfig) IdentityHash() string {
	n, err := c.Normalize()
	if err != nil {
		return ""
	}
	data, _ := json.Marshal(n)
	return fmt.Sprintf("%x", sha256.Sum256(data))
}

func lower(s string) string { return strings.ToLower(strings.TrimSpace(s)) }
func isUpperAZ(b byte) bool { return b >= 'A' && b <= 'Z' }

func sameStringSet(a, b []string) bool {
	if len(a) != len(b) {
		return false
	}
	seen := map[string]bool{}
	for _, s := range a {
		if seen[s] {
			return false
		}
		seen[s] = true
	}
	for _, s := range b {
		if !seen[s] {
			return false
		}
	}
	return true
}

func rejectNullsAndTrailing(data []byte) error {
	dec := json.NewDecoder(bytes.NewReader(data))
	var v any
	if err := dec.Decode(&v); err != nil {
		return fmt.Errorf("aether config: %w", err)
	}
	if _, ok := v.(map[string]any); !ok {
		return errors.New("aether config: top level must be a JSON object")
	}
	var extra any
	if err := dec.Decode(&extra); !errors.Is(err, io.EOF) {
		if err == nil {
			return errors.New("aether config: trailing data after the JSON object")
		}
		return fmt.Errorf("aether config: %w", err)
	}
	return rejectNulls(v, "")
}

func rejectNulls(v any, path string) error {
	switch t := v.(type) {
	case nil:
		// Older/zero settings serialized these empty slices as null.
		// Normalize them to empty in Normalize; every other null and
		// every wrong type/value remains strictly rejected.
		if path == "common.dns" || path == "psiphon.cdnSets" {
			return nil
		}
		return fmt.Errorf("aether config: %s must not be null", path)
	case map[string]any:
		for k, child := range t {
			p := k
			if path != "" {
				p = path + "." + k
			}
			if err := rejectNulls(child, p); err != nil {
				return err
			}
		}
	case []any:
		for i, child := range t {
			if err := rejectNulls(child, fmt.Sprintf("%s[%d]", path, i)); err != nil {
				return err
			}
		}
	}
	return nil
}

// Legacy capability specs: the pinned archive declares schema-v1 choices.
type protocolSpec struct {
	transports []string
	placements []string
	exitLoc    bool
}

var protocolSpecs = map[string]protocolSpec{
	ProtocolMASQUE:      {[]string{"auto", "h2", "h3"}, []string{"none", "psiphon-only", "warp-first", "psiphon-first"}, true},
	ProtocolWG:          {[]string{"auto", "udp"}, []string{"none", "psiphon-only", "warp-first"}, true},
	ProtocolGool:        {[]string{"auto", "h2", "h3"}, []string{"none", "psiphon-only", "warp-first", "psiphon-first"}, true},
	ProtocolMim:         {[]string{"auto", "h2", "h3"}, []string{"none", "psiphon-only", "warp-first", "psiphon-first"}, true},
	ProtocolGoolClassic: {[]string{"auto", "udp"}, []string{"none", "psiphon-only", "warp-first"}, true},
}

// Capability is the engine archive's capability.json contract. The
// warp-engine action extracts it by allowlist and checks its identity; the
// core checks the full contract here before any later package trusts it.
type Capability struct {
	SchemaVersion int                  `json:"schemaVersion"`
	EngineRelease string               `json:"engineRelease"`
	Helper        HelperCapability     `json:"helper"`
	Psiphon       PsiphonCapability    `json:"psiphon"`
	Runtime       RuntimeCapability    `json:"runtime"`
	ConfigFields  []string             `json:"configFields"`
	Protocols     []ProtocolCapability `json:"protocols"`
}

// HelperCapability describes the packaged Psiphon helper inside an engine
// archive. RelativePath is the archive path (pt/psiphon-tunnel-core, or
// pt/psiphon-tunnel-core.exe on Windows); Android packaging renames the same
// file to libpsiphon.so in the APK's native library folder.
type HelperCapability struct {
	Name         string `json:"name"`
	Required     bool   `json:"required"`
	RelativePath string `json:"relativePath"`
}

// PsiphonCapability is the fail-closed runtime-config contract. The
// pinned engine must declare no baked identity/server list, require a
// core-supplied runtime config, accept the exact public bootstrap, and
// support a future dedicated config; anything else is rejected.
type PsiphonCapability struct {
	BakedIdentity            bool `json:"bakedIdentity"`
	BakedServerList          bool `json:"bakedServerList"`
	RuntimeConfigRequired    bool `json:"runtimeConfigRequired"`
	PublicBootstrap          bool `json:"publicBootstrap"`
	DedicatedConfigSupported bool `json:"dedicatedConfigSupported"`
}

// RuntimeCapability pins the engine/helper linkage the client relies on:
// static C++ (no libc++_shared.so beside the Android engine/helper), so the
// core does not set LD_LIBRARY_PATH for it.
type RuntimeCapability struct {
	StaticCpp            bool `json:"staticCpp"`
	RequiresLibcxxShared bool `json:"requiresLibcxxShared"`
}

// ProtocolCapability is one protocol's supported choices.
type ProtocolCapability struct {
	Name                string   `json:"name"`
	Transports          []string `json:"transports"`
	Placements          []string `json:"placements"`
	ScanModes           []string `json:"scanModes"`
	IPVersions          []string `json:"ipVersions"`
	SupportsExitLoc     bool     `json:"supportsExitLoc"`
	SupportsObfuscation bool     `json:"supportsObfuscation"`
	SupportsNoize       bool     `json:"supportsNoize"`
}

// RequiredCapability is the exact capability the pinned engine release must
// declare. The helper relative path is the non-Windows form; the Windows
// archive's .exe form is accepted by ValidateCapability.
func RequiredCapability() Capability {
	protocols := make([]ProtocolCapability, 0, len(ProtocolOrder))
	for _, name := range ProtocolOrder {
		spec := protocolSpecs[name]
		protocols = append(protocols, ProtocolCapability{
			Name:                name,
			Transports:          slices.Clone(spec.transports),
			Placements:          slices.Clone(spec.placements),
			ScanModes:           slices.Clone(aetherScans),
			IPVersions:          slices.Clone(aetherIPVers),
			SupportsExitLoc:     spec.exitLoc,
			SupportsObfuscation: true,
			SupportsNoize:       true,
		})
	}
	return Capability{
		SchemaVersion: CapabilitySchemaVersion,
		EngineRelease: RequiredEngineRelease,
		Helper: HelperCapability{
			Name:         HelperName,
			Required:     true,
			RelativePath: HelperRelativeDir + "/" + HelperName,
		},
		Psiphon: PsiphonCapability{
			BakedIdentity:            false,
			BakedServerList:          false,
			RuntimeConfigRequired:    true,
			PublicBootstrap:          true,
			DedicatedConfigSupported: true,
		},
		Runtime: RuntimeCapability{
			StaticCpp:            true,
			RequiresLibcxxShared: false,
		},
		ConfigFields: slices.Clone(AetherConfigFields),
		Protocols:    protocols,
	}
}

// ParseCapability strictly parses and validates one capability.json object.
func ParseCapability(data []byte) (Capability, error) {
	if err := rejectNullsAndTrailing(data); err != nil {
		return Capability{}, err
	}
	var cap Capability
	dec := json.NewDecoder(bytes.NewReader(data))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&cap); err != nil {
		return Capability{}, fmt.Errorf("aether capability: %w", err)
	}
	if err := cap.Validate(); err != nil {
		return Capability{}, err
	}
	// Canonical protocol order for callers that compare or display it.
	slices.SortFunc(cap.Protocols, func(a, b ProtocolCapability) int {
		return slices.Index(ProtocolOrder, a.Name) - slices.Index(ProtocolOrder, b.Name)
	})
	return cap, nil
}

// Validate checks c against RequiredCapability exactly (set-wise for lists,
// so archive generation order does not matter, but duplicates and extras do).
func (c Capability) Validate() error {
	want := RequiredCapability()
	if c.SchemaVersion != want.SchemaVersion {
		return fmt.Errorf("aether capability: schemaVersion %d is not supported (want %d)", c.SchemaVersion, want.SchemaVersion)
	}
	if c.EngineRelease != want.EngineRelease {
		return fmt.Errorf("aether capability: engineRelease %q is not the pinned %q", c.EngineRelease, want.EngineRelease)
	}
	if c.Helper.Name != HelperName || !c.Helper.Required {
		return fmt.Errorf("aether capability: helper must be required %q", HelperName)
	}
	if c.Helper.RelativePath != HelperRelativeDir+"/"+HelperName &&
		c.Helper.RelativePath != HelperRelativeDir+"/"+HelperName+".exe" {
		return fmt.Errorf("aether capability: helper.relativePath %q is not pt/%s[.exe]", c.Helper.RelativePath, HelperName)
	}
	if c.Psiphon != want.Psiphon {
		return fmt.Errorf("aether capability: psiphon %+v violates the fail-closed runtime-config contract (no baked identity/server list, public bootstrap or dedicated config required)", c.Psiphon)
	}
	if c.Runtime != want.Runtime {
		return fmt.Errorf("aether capability: runtime %+v is not static C++ without libc++_shared", c.Runtime)
	}
	if !sameStringSet(c.ConfigFields, want.ConfigFields) {
		return fmt.Errorf("aether capability: configFields %v do not match schema v1 %v", c.ConfigFields, want.ConfigFields)
	}
	for _, field := range c.ConfigFields {
		if slices.Contains(LockedAetherFields, field) {
			return fmt.Errorf("aether capability: configFields contains locked internal field %q", field)
		}
	}
	if len(c.Protocols) != len(want.Protocols) {
		return fmt.Errorf("aether capability: %d protocols, want %d (%s)", len(c.Protocols), len(want.Protocols), strings.Join(ProtocolOrder, ", "))
	}
	byName := map[string]ProtocolCapability{}
	for _, p := range c.Protocols {
		if _, dup := byName[p.Name]; dup {
			return fmt.Errorf("aether capability: protocol %q listed twice", p.Name)
		}
		byName[p.Name] = p
	}
	for _, w := range want.Protocols {
		p, ok := byName[w.Name]
		if !ok {
			return fmt.Errorf("aether capability: protocol %q is missing", w.Name)
		}
		if !sameStringSet(p.Transports, w.Transports) ||
			!sameStringSet(p.Placements, w.Placements) ||
			!sameStringSet(p.ScanModes, w.ScanModes) ||
			!sameStringSet(p.IPVersions, w.IPVersions) ||
			p.SupportsExitLoc != w.SupportsExitLoc ||
			p.SupportsObfuscation != w.SupportsObfuscation ||
			p.SupportsNoize != w.SupportsNoize {
			return fmt.Errorf("aether capability: protocol %q does not match the required contract: %+v", w.Name, p)
		}
	}
	return nil
}
