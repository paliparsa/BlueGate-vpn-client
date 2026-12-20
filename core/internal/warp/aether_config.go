package warp

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"slices"
	"strings"
)

// The Aether configuration contract is deliberately separate from the
// connection-mode machinery: package 1 packages the engine/helper and pins
// the schema a later UI may edit, but it does not add a Psiphon tab, a shop
// entitlement, or a new core connection mode.
//
// Only user-level choices are in the schema. Locked/internal fields are
// absent by design and are rejected as unknown fields: bind/listen addresses,
// SOCKS ports, executable/helper paths, identity or Psiphon config paths,
// upstream proxies, license keys, server lists, and credentials. In
// particular any Psiphon identity, propagation-channel/sponsor ID, or server
// list baked into an Aether build must never be used: a later package may
// start the helper only from an authorized, core-supplied config, and must
// fail closed without one (see Capability.Psiphon). The core owns those
// values when a later package wires the engine up.
const (
	AetherConfigSchemaVersion = 1
	CapabilitySchemaVersion   = 1

	// RequiredEngineRelease is the BlueGate-WARP release the client packages.
	// The warp-engine action downloads exactly this release and fails closed
	// until its archive checksums are pinned there.
	RequiredEngineRelease = "bluegate-v2.5.0-1"

	HelperName        = "psiphon-tunnel-core"
	HelperRelativeDir = "pt"
)

// Aether protocols.
const (
	ProtocolMASQUE       = "masque"
	ProtocolWG           = "wg"
	ProtocolGool         = "gool"
	ProtocolMim          = "mim"
	ProtocolWGOverMASQUE = "wg-over-masque"
)

// Aether transports. "auto" lets the engine choose among the transports the
// selected protocol supports.
const (
	TransportAuto = "auto"
	TransportH2   = "h2"
	TransportH3   = "h3"
	TransportUDP  = "udp"
)

// Aether placements. Placement is explicit in the schema so a later UI can
// show it, but each protocol has exactly one valid placement: gool puts the
// Psiphon helper first, mim puts WARP first, and the direct WARP protocols
// have no helper placement.
const (
	PlacementNone         = "none"
	PlacementPsiphonFirst = "psiphon-first"
	PlacementWarpFirst    = "warp-first"
)

// Aether modes and scan policies.
const (
	ModeAuto    = "auto"
	ModeManual  = "manual"
	ModeFast    = "fast"
	ModeStable  = "stable"
	ModeStealth = "stealth"

	ScanOff   = "off"
	ScanQuick = "quick"
	ScanTurbo = "turbo"
	ScanFull  = "full"
)

// Aether IP versions.
const (
	IPVersionAuto = "auto"
	IPVersionIPv4 = "ipv4"
	IPVersionIPv6 = "ipv6"
	IPVersionDual = "dual"
)

// Obfuscation profiles.
const (
	ObfuscationOff      = "off"
	ObfuscationLight    = "light"
	ObfuscationBalanced = "balanced"
	ObfuscationStrong   = "strong"
)

// AetherConfig is schema version 1 of the user-level Aether settings.
// The zero value is not valid; use DefaultAetherConfig or ParseAetherConfig.
type AetherConfig struct {
	SchemaVersion int         `json:"schemaVersion"`
	Protocol      string      `json:"protocol"`
	Transport     string      `json:"transport"`
	Placement     string      `json:"placement"`
	Region        string      `json:"region"`
	Mode          string      `json:"mode"`
	Scan          string      `json:"scan"`
	Obfuscation   Obfuscation `json:"obfuscation"`
	IPVersion     string      `json:"ipVersion"`
	ExitLoc       string      `json:"exitLoc"`
	Advanced      Advanced    `json:"advanced"`
}

// Obfuscation is the traffic-shaping choice. Noize is the decoy/noise packet
// policy nested under it; it cannot be enabled while the profile is off.
type Obfuscation struct {
	Profile string `json:"profile"`
	Noize   Noize  `json:"noize"`
}

// Noize bounds are validated against the obfuscation profile. A disabled
// Noize must carry zero numeric fields so a saved config cannot smuggle a
// second, inactive policy that a later reader might apply differently.
type Noize struct {
	Enabled    bool `json:"enabled"`
	Packets    int  `json:"packets"`
	MinBytes   int  `json:"minBytes"`
	MaxBytes   int  `json:"maxBytes"`
	IntervalMs int  `json:"intervalMs"`
}

// Advanced holds bounded numeric choices. Zero means "engine default" for
// MTU, keepalive, endpoint port, scan concurrency, and Psiphon timeout.
type Advanced struct {
	MTU                     int       `json:"mtu"`
	KeepaliveSeconds        int       `json:"keepaliveSeconds"`
	HandshakeTimeoutSeconds int       `json:"handshakeTimeoutSeconds"`
	EndpointPort            int       `json:"endpointPort"`
	ScanConcurrency         int       `json:"scanConcurrency"`
	ScanTimeoutSeconds      int       `json:"scanTimeoutSeconds"`
	Reconnect               Reconnect `json:"reconnect"`
	PsiphonProtocols        []string  `json:"psiphonProtocols"`
	PsiphonTimeoutSeconds   int       `json:"psiphonTimeoutSeconds"`
}

// Reconnect is the bounded restart policy. MaxAttempts 0 means no fixed cap;
// the backoff bounds still apply. A disabled policy is normalized to zeros.
type Reconnect struct {
	Enabled          bool `json:"enabled"`
	MaxAttempts      int  `json:"maxAttempts"`
	InitialBackoffMs int  `json:"initialBackoffMs"`
	MaxBackoffMs     int  `json:"maxBackoffMs"`
}

// DefaultAetherConfig is the schema-v1 default: today's direct MASQUE/WARP
// shape, with no helper placement and no selectable exit location.
func DefaultAetherConfig() AetherConfig {
	return AetherConfig{
		SchemaVersion: AetherConfigSchemaVersion,
		Protocol:      ProtocolMASQUE,
		Transport:     TransportAuto,
		Placement:     PlacementNone,
		Region:        "auto",
		Mode:          ModeAuto,
		Scan:          ScanTurbo,
		Obfuscation: Obfuscation{
			Profile: ObfuscationOff,
			Noize:   Noize{},
		},
		IPVersion: IPVersionAuto,
		ExitLoc:   "auto",
		Advanced: Advanced{
			HandshakeTimeoutSeconds: 30,
			ScanTimeoutSeconds:      45,
			Reconnect: Reconnect{
				Enabled:          true,
				InitialBackoffMs: 2000,
				MaxBackoffMs:     60000,
			},
			PsiphonProtocols: []string{},
		},
	}
}

type protocolSpec struct {
	transports    []string
	placement     string
	exitLoc       bool
	psiphon       bool
	maxMTU        int
	endpointPorts []int // empty: any valid port; nil entry 0 is always allowed
}

var protocolSpecs = map[string]protocolSpec{
	ProtocolMASQUE: {
		transports:    []string{TransportAuto, TransportH2, TransportH3},
		placement:     PlacementNone,
		maxMTU:        1500,
		endpointPorts: []int{443, 8443},
	},
	ProtocolWG: {
		transports: []string{TransportAuto, TransportUDP},
		placement:  PlacementNone,
		maxMTU:     1420,
	},
	ProtocolGool: {
		transports: []string{TransportAuto, TransportUDP, TransportH2, TransportH3},
		placement:  PlacementPsiphonFirst,
		exitLoc:    true,
		psiphon:    true,
		maxMTU:     1420,
	},
	ProtocolMim: {
		transports:    []string{TransportAuto, TransportH2, TransportH3},
		placement:     PlacementWarpFirst,
		exitLoc:       true,
		psiphon:       true,
		maxMTU:        1500,
		endpointPorts: []int{443, 8443},
	},
	ProtocolWGOverMASQUE: {
		transports:    []string{TransportAuto, TransportH2, TransportH3},
		placement:     PlacementNone,
		maxMTU:        1500,
		endpointPorts: []int{443, 8443},
	},
}

// ProtocolOrder is the canonical protocol order used by the capability
// contract.
var ProtocolOrder = []string{
	ProtocolMASQUE,
	ProtocolWG,
	ProtocolGool,
	ProtocolMim,
	ProtocolWGOverMASQUE,
}

var (
	aetherRegions = []string{
		"auto", "africa", "asia", "europe", "middle-east", "north-america",
		"oceania", "south-america",
	}
	aetherModes     = []string{ModeAuto, ModeManual, ModeFast, ModeStable, ModeStealth}
	aetherScans     = []string{ScanOff, ScanQuick, ScanTurbo, ScanFull}
	aetherIPVers    = []string{IPVersionAuto, IPVersionIPv4, IPVersionIPv6, IPVersionDual}
	obfuscationProf = []string{ObfuscationOff, ObfuscationLight, ObfuscationBalanced, ObfuscationStrong}
	psiphonProtos   = []string{
		"ssh", "obfuscated-ssh", "quic", "tls", "https", "meek",
		"fronted-meek", "unfronted-meek", "conjure",
	}
)

// AetherConfigFields is the exact top-level field list of schema v1. The
// capability file must declare the same list; anything else (in particular a
// locked internal field) is a contract mismatch.
var AetherConfigFields = []string{
	"schemaVersion", "protocol", "transport", "placement", "region", "mode",
	"scan", "obfuscation", "ipVersion", "exitLoc", "advanced",
}

// LockedAetherFields names internal fields that must never appear in the
// user-level schema or in a capability file's config field list.
var LockedAetherFields = []string{
	"bind", "listen", "socksPort", "helperPath", "executablePath",
	"identityPath", "psiphonConfigPath", "upstreamProxy", "licenseKey",
	"serverList", "credentials",
	// Psiphon identity material: never user config, never baked-in defaults.
	"psiphonIdentity", "propagationChannelId", "sponsorId", "psiphonServerList",
	"authorizedConfig",
}

// ParseAetherConfig strictly parses one schema-v1 JSON object. Omitted
// fields take defaults, except schemaVersion, which must be present and
// exactly 1. Unknown fields (including every locked internal field), nulls,
// trailing data, and dependency violations are rejected.
func ParseAetherConfig(data []byte) (AetherConfig, error) {
	if err := rejectNullsAndTrailing(data); err != nil {
		return AetherConfig{}, err
	}
	var present map[string]json.RawMessage
	if err := json.Unmarshal(data, &present); err != nil {
		return AetherConfig{}, fmt.Errorf("aether config: %w", err)
	}
	if _, ok := present["schemaVersion"]; !ok {
		return AetherConfig{}, errors.New("aether config: schemaVersion is required")
	}
	// Decode through an alias so AetherConfig.UnmarshalJSON (which calls
	// this parser for config.json) does not recurse.
	type aetherConfigAlias AetherConfig
	decoded := aetherConfigAlias(DefaultAetherConfig())
	dec := json.NewDecoder(bytes.NewReader(data))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&decoded); err != nil {
		return AetherConfig{}, fmt.Errorf("aether config: %w", err)
	}
	return AetherConfig(decoded).Normalize()
}

// UnmarshalJSON lets config.json carry a partial "aether" object: omitted
// fields keep schema defaults, unknown/locked fields fail the load's strict
// validation instead of being silently dropped. A missing "aether" object in
// an older config.json leaves DefaultAetherConfig in place.
func (c *AetherConfig) UnmarshalJSON(data []byte) error {
	if string(bytes.TrimSpace(data)) == "null" {
		return errors.New("aether config: null is not a config")
	}
	// config.json predates the schema: when the object is present but has no
	// schemaVersion, treat it as v1 rather than refusing to start. The
	// standalone ParseAetherConfig stays strict for API/shop payloads.
	var present map[string]json.RawMessage
	if err := json.Unmarshal(data, &present); err != nil {
		return fmt.Errorf("aether config: %w", err)
	}
	if _, ok := present["schemaVersion"]; !ok {
		merged := make(map[string]json.RawMessage, len(present)+1)
		for k, v := range present {
			merged[k] = v
		}
		merged["schemaVersion"] = json.RawMessage("1")
		var err error
		data, err = json.Marshal(merged)
		if err != nil {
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

// Normalize canonicalizes enum casing/whitespace and validates every field
// and cross-field dependency, returning the config to save/use.
func (c AetherConfig) Normalize() (AetherConfig, error) {
	out := c
	out.Protocol = lower(out.Protocol)
	out.Transport = lower(out.Transport)
	out.Placement = lower(out.Placement)
	out.Region = lower(out.Region)
	out.Mode = lower(out.Mode)
	out.Scan = lower(out.Scan)
	out.Obfuscation.Profile = lower(out.Obfuscation.Profile)
	out.IPVersion = lower(out.IPVersion)
	out.ExitLoc = strings.TrimSpace(out.ExitLoc)
	if strings.EqualFold(out.ExitLoc, "auto") {
		out.ExitLoc = "auto"
	} else {
		out.ExitLoc = strings.ToUpper(out.ExitLoc)
	}
	if out.Advanced.PsiphonProtocols == nil {
		out.Advanced.PsiphonProtocols = []string{}
	} else {
		out.Advanced.PsiphonProtocols = slices.Clone(out.Advanced.PsiphonProtocols)
		for i := range out.Advanced.PsiphonProtocols {
			out.Advanced.PsiphonProtocols[i] = lower(out.Advanced.PsiphonProtocols[i])
		}
	}
	if !out.Advanced.Reconnect.Enabled {
		out.Advanced.Reconnect = Reconnect{}
	}

	if out.SchemaVersion != AetherConfigSchemaVersion {
		return AetherConfig{}, fmt.Errorf("aether config: schemaVersion %d is not supported (want %d)", out.SchemaVersion, AetherConfigSchemaVersion)
	}
	spec, ok := protocolSpecs[out.Protocol]
	if !ok {
		return AetherConfig{}, fmt.Errorf("aether config: protocol %q is not one of %s", out.Protocol, strings.Join(ProtocolOrder, ", "))
	}
	if !slices.Contains(spec.transports, out.Transport) {
		return AetherConfig{}, fmt.Errorf("aether config: transport %q is not valid for protocol %q (want %s)", out.Transport, out.Protocol, strings.Join(spec.transports, ", "))
	}
	if out.Placement != spec.placement {
		return AetherConfig{}, fmt.Errorf("aether config: placement %q is not valid for protocol %q (want %q)", out.Placement, out.Protocol, spec.placement)
	}
	if !slices.Contains(aetherRegions, out.Region) {
		return AetherConfig{}, fmt.Errorf("aether config: region %q is not one of %s", out.Region, strings.Join(aetherRegions, ", "))
	}
	if !slices.Contains(aetherModes, out.Mode) {
		return AetherConfig{}, fmt.Errorf("aether config: mode %q is not one of %s", out.Mode, strings.Join(aetherModes, ", "))
	}
	if !slices.Contains(aetherScans, out.Scan) {
		return AetherConfig{}, fmt.Errorf("aether config: scan %q is not one of %s", out.Scan, strings.Join(aetherScans, ", "))
	}
	if !slices.Contains(aetherIPVers, out.IPVersion) {
		return AetherConfig{}, fmt.Errorf("aether config: ipVersion %q is not one of %s", out.IPVersion, strings.Join(aetherIPVers, ", "))
	}
	if out.ExitLoc != "auto" {
		if len(out.ExitLoc) != 2 || !isUpperAZ(out.ExitLoc[0]) || !isUpperAZ(out.ExitLoc[1]) {
			return AetherConfig{}, fmt.Errorf("aether config: exitLoc %q is not \"auto\" or a two-letter country code", out.ExitLoc)
		}
		if !spec.exitLoc {
			return AetherConfig{}, fmt.Errorf("aether config: exitLoc is only selectable for gool and mim, not %q", out.Protocol)
		}
	}

	// Mode/scan dependencies.
	switch out.Mode {
	case ModeFast:
		if out.Scan != ScanQuick && out.Scan != ScanTurbo {
			return AetherConfig{}, fmt.Errorf("aether config: mode %q requires scan quick or turbo, not %q", out.Mode, out.Scan)
		}
	case ModeStable:
		if out.Scan != ScanTurbo && out.Scan != ScanFull {
			return AetherConfig{}, fmt.Errorf("aether config: mode %q requires scan turbo or full, not %q", out.Mode, out.Scan)
		}
	case ModeStealth:
		if out.Obfuscation.Profile != ObfuscationBalanced && out.Obfuscation.Profile != ObfuscationStrong {
			return AetherConfig{}, fmt.Errorf("aether config: mode %q requires obfuscation profile balanced or strong, not %q", out.Mode, out.Obfuscation.Profile)
		}
		if !out.Obfuscation.Noize.Enabled {
			return AetherConfig{}, fmt.Errorf("aether config: mode %q requires obfuscation.noize.enabled", out.Mode)
		}
	}
	if out.Scan == ScanOff && out.Mode != ModeManual {
		return AetherConfig{}, fmt.Errorf("aether config: scan off requires mode manual, not %q", out.Mode)
	}
	if out.IPVersion == IPVersionDual && out.Scan == ScanOff {
		return AetherConfig{}, errors.New("aether config: ipVersion dual requires a scan policy other than off")
	}

	// Obfuscation / noize.
	if !slices.Contains(obfuscationProf, out.Obfuscation.Profile) {
		return AetherConfig{}, fmt.Errorf("aether config: obfuscation.profile %q is not one of %s", out.Obfuscation.Profile, strings.Join(obfuscationProf, ", "))
	}
	noize := out.Obfuscation.Noize
	if out.Obfuscation.Profile == ObfuscationOff && noize.Enabled {
		return AetherConfig{}, errors.New("aether config: obfuscation.noize cannot be enabled while obfuscation.profile is off")
	}
	if !noize.Enabled {
		if noize.Packets != 0 || noize.MinBytes != 0 || noize.MaxBytes != 0 || noize.IntervalMs != 0 {
			return AetherConfig{}, errors.New("aether config: disabled obfuscation.noize must carry zero packets/minBytes/maxBytes/intervalMs")
		}
	} else {
		maxPackets := map[string]int{ObfuscationLight: 8, ObfuscationBalanced: 24, ObfuscationStrong: 64}[out.Obfuscation.Profile]
		if noize.Packets < 1 || noize.Packets > maxPackets {
			return AetherConfig{}, fmt.Errorf("aether config: obfuscation.noize.packets %d is outside 1..%d for profile %q", noize.Packets, maxPackets, out.Obfuscation.Profile)
		}
		if noize.MinBytes < 64 || noize.MaxBytes < noize.MinBytes || noize.MaxBytes > 1400 {
			return AetherConfig{}, fmt.Errorf("aether config: obfuscation.noize byte range %d..%d is outside 64..1400 or inverted", noize.MinBytes, noize.MaxBytes)
		}
		if noize.IntervalMs < 0 || noize.IntervalMs > 1000 {
			return AetherConfig{}, fmt.Errorf("aether config: obfuscation.noize.intervalMs %d is outside 0..1000", noize.IntervalMs)
		}
	}

	// Advanced bounds and dependencies.
	adv := out.Advanced
	if adv.MTU != 0 && (adv.MTU < 1280 || adv.MTU > spec.maxMTU) {
		return AetherConfig{}, fmt.Errorf("aether config: advanced.mtu %d is outside 0 (auto) or 1280..%d for protocol %q", adv.MTU, spec.maxMTU, out.Protocol)
	}
	if adv.KeepaliveSeconds < 0 || adv.KeepaliveSeconds > 120 {
		return AetherConfig{}, fmt.Errorf("aether config: advanced.keepaliveSeconds %d is outside 0..120", adv.KeepaliveSeconds)
	}
	if adv.HandshakeTimeoutSeconds < 5 || adv.HandshakeTimeoutSeconds > 120 {
		return AetherConfig{}, fmt.Errorf("aether config: advanced.handshakeTimeoutSeconds %d is outside 5..120", adv.HandshakeTimeoutSeconds)
	}
	if adv.EndpointPort < 0 || adv.EndpointPort > 65535 {
		return AetherConfig{}, fmt.Errorf("aether config: advanced.endpointPort %d is outside 0..65535", adv.EndpointPort)
	}
	if adv.EndpointPort != 0 && len(spec.endpointPorts) > 0 && !slices.Contains(spec.endpointPorts, adv.EndpointPort) {
		return AetherConfig{}, fmt.Errorf("aether config: advanced.endpointPort %d is not valid for protocol %q (want 0, %v)", adv.EndpointPort, out.Protocol, spec.endpointPorts)
	}
	if adv.ScanConcurrency < 0 || adv.ScanConcurrency > 256 {
		return AetherConfig{}, fmt.Errorf("aether config: advanced.scanConcurrency %d is outside 0..256", adv.ScanConcurrency)
	}
	if adv.ScanTimeoutSeconds < 5 || adv.ScanTimeoutSeconds > 300 {
		return AetherConfig{}, fmt.Errorf("aether config: advanced.scanTimeoutSeconds %d is outside 5..300", adv.ScanTimeoutSeconds)
	}
	if out.Scan == ScanOff && adv.ScanConcurrency != 0 {
		return AetherConfig{}, errors.New("aether config: advanced.scanConcurrency must be 0 while scan is off")
	}
	if adv.Reconnect.Enabled {
		r := adv.Reconnect
		if r.MaxAttempts < 0 || r.MaxAttempts > 100 {
			return AetherConfig{}, fmt.Errorf("aether config: advanced.reconnect.maxAttempts %d is outside 0..100", r.MaxAttempts)
		}
		if r.InitialBackoffMs < 100 || r.InitialBackoffMs > 60000 {
			return AetherConfig{}, fmt.Errorf("aether config: advanced.reconnect.initialBackoffMs %d is outside 100..60000", r.InitialBackoffMs)
		}
		if r.MaxBackoffMs < r.InitialBackoffMs || r.MaxBackoffMs > 600000 {
			return AetherConfig{}, fmt.Errorf("aether config: advanced.reconnect.maxBackoffMs %d must be at least initialBackoffMs and at most 600000", r.MaxBackoffMs)
		}
	}
	if !spec.psiphon {
		if len(adv.PsiphonProtocols) > 0 {
			return AetherConfig{}, fmt.Errorf("aether config: advanced.psiphonProtocols is only valid for gool and mim, not %q", out.Protocol)
		}
		if adv.PsiphonTimeoutSeconds != 0 {
			return AetherConfig{}, fmt.Errorf("aether config: advanced.psiphonTimeoutSeconds is only valid for gool and mim, not %q", out.Protocol)
		}
	} else {
		if adv.PsiphonTimeoutSeconds < 0 || adv.PsiphonTimeoutSeconds > 300 {
			return AetherConfig{}, fmt.Errorf("aether config: advanced.psiphonTimeoutSeconds %d is outside 0..300", adv.PsiphonTimeoutSeconds)
		}
		seen := map[string]bool{}
		for _, p := range adv.PsiphonProtocols {
			if !slices.Contains(psiphonProtos, p) {
				return AetherConfig{}, fmt.Errorf("aether config: advanced.psiphonProtocols entry %q is not one of %s", p, strings.Join(psiphonProtos, ", "))
			}
			if seen[p] {
				return AetherConfig{}, fmt.Errorf("aether config: advanced.psiphonProtocols lists %q twice", p)
			}
			seen[p] = true
		}
	}
	return out, nil
}

// Validate reports whether c is a valid schema-v1 config.
func (c AetherConfig) Validate() error {
	_, err := c.Normalize()
	return err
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

// PsiphonCapability is the fail-closed authorized-config contract. The
// pinned engine must declare that it carries no usable baked Psiphon
// identity or server list and that an authorized, core-supplied config is
// required; anything else is rejected, so a build with baked IDs can never
// be packaged by accident.
type PsiphonCapability struct {
	BakedIdentity            bool `json:"bakedIdentity"`
	BakedServerList          bool `json:"bakedServerList"`
	AuthorizedConfigRequired bool `json:"authorizedConfigRequired"`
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
			Placements:          []string{spec.placement},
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
			AuthorizedConfigRequired: true,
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
		return fmt.Errorf("aether capability: psiphon %+v violates the fail-closed authorized-config contract (no baked identity/server list, authorized config required)", c.Psiphon)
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

// rejectNullsAndTrailing requires exactly one JSON object with no nulls:
// null would otherwise decode as a zero value and blur "omitted" (default)
// with an explicit, invalid choice.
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
		return fmt.Errorf("aether config: %s must not be null", path)
	case map[string]any:
		for k, child := range t {
			childPath := k
			if path != "" {
				childPath = path + "." + k
			}
			if err := rejectNulls(child, childPath); err != nil {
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
