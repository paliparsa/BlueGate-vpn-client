// Package xrayprofile models Xray share-link profiles (VLESS, VMess,
// Trojan, Shadowsocks), parses links and subscription bodies, serializes
// profiles back to links, and builds deterministic Xray JSON configs.
//
// This is BlueGate's own implementation for the Xray engine mode. It does
// not contain code from PattNG/PattN (GPL-3.0); the engine binary itself
// is Xray-core (MPL-2.0), patterniha fork build. See docs/xray-engine.md.
package xrayprofile

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"strings"
)

// Protocol identifies the proxy protocol of a profile.
type Protocol string

const (
	ProtocolVLESS       Protocol = "vless"
	ProtocolVMess       Protocol = "vmess"
	ProtocolTrojan      Protocol = "trojan"
	ProtocolShadowsocks Protocol = "ss"
	ProtocolSocks       Protocol = "socks"
	ProtocolHTTP        Protocol = "http"
	ProtocolWireGuard   Protocol = "wireguard"
	// ProtocolCustom is a raw Xray outbound JSON profile, carried in
	// links as custom://<base64url JSON>#name.
	ProtocolCustom Protocol = "custom"
)

// Security is the transport security layer.
type Security string

const (
	SecurityNone    Security = "none"
	SecurityTLS     Security = "tls"
	SecurityReality Security = "reality"
)

// Profile is one Xray server profile parsed from a share link.
type Profile struct {
	// ID is a stable identifier. When empty at parse time it is derived
	// from a hash of the raw link.
	ID string `json:"id"`
	// Name is the remark shown to the user (link fragment / vmess ps).
	Name string `json:"name,omitempty"`

	Protocol Protocol `json:"protocol"`
	Address  string   `json:"address"`
	Port     int      `json:"port"`

	// UUID is used by VLESS/VMess; Password by Trojan/Shadowsocks.
	UUID     string `json:"uuid,omitempty"`
	Password string `json:"password,omitempty"`
	// Method is the Shadowsocks cipher; AlterID/SecurityCipher are VMess.
	Method         string `json:"method,omitempty"`
	AlterID        int    `json:"alterId,omitempty"`
	SecurityCipher string `json:"securityCipher,omitempty"`

	// Encryption and Flow are VLESS fields (encryption usually "none",
	// flow e.g. "xtls-rprx-vision").
	Encryption string `json:"encryption,omitempty"`
	Flow       string `json:"flow,omitempty"`

	// Transport is the stream transport: tcp, kcp, ws, httpupgrade,
	// xhttp, h2, grpc, xdrive (legacy http/quic links still parse).
	Transport string `json:"transport,omitempty"`
	// Host is the transport host, Path the transport path (the
	// xdrive remote folder), ServiceName the gRPC service name and
	// Authority the gRPC authority, kept apart as in PattNG.
	Host        string `json:"host,omitempty"`
	Path        string `json:"path,omitempty"`
	ServiceName string `json:"serviceName,omitempty"`
	Authority   string `json:"authority,omitempty"`
	// Mode is the gRPC mode; XhttpMode the XHTTP mode. Kept apart
	// so switching transports loses neither.
	Mode      string `json:"mode,omitempty"`
	XhttpMode string `json:"xhttpMode,omitempty"`
	// HeaderType is the tcp/kcp header camouflage type (none, http, ...).
	HeaderType string `json:"headerType,omitempty"`
	// Seed, KcpMtu and KcpTti are the mKCP fields.
	Seed   string `json:"seed,omitempty"`
	KcpMtu int    `json:"kcpMtu,omitempty"`
	KcpTti int    `json:"kcpTti,omitempty"`
	// XhttpExtra is the raw XHTTP Extra JSON object.
	XhttpExtra string `json:"xhttpExtra,omitempty"`
	// XdriveService, XdriveSecrets (comma separated) and
	// XdriveExtra (raw JSON object) are the xdrive fields.
	XdriveService string `json:"xdriveService,omitempty"`
	XdriveSecrets string `json:"xdriveSecrets,omitempty"`
	XdriveExtra   string `json:"xdriveExtra,omitempty"`

	Security Security `json:"security,omitempty"`
	SNI      string   `json:"sni,omitempty"`
	ALPN     []string `json:"alpn,omitempty"`
	// Fingerprint is the uTLS fingerprint (chrome, firefox, ...).
	Fingerprint string `json:"fingerprint,omitempty"`
	// REALITY fields.
	PublicKey     string `json:"publicKey,omitempty"`
	ShortID       string `json:"shortId,omitempty"`
	SpiderX       string `json:"spiderX,omitempty"`
	Mldsa65Verify string `json:"mldsa65Verify,omitempty"`

	// CipherSuites is passed through to tlsSettings/realitySettings
	// (patterniha/Patt extra).
	CipherSuites string `json:"cipherSuites,omitempty"`
	// AllowInsecure skips TLS certificate verification.
	AllowInsecure bool `json:"allowInsecure,omitempty"`
	// UnsafeFingerprint requests the patterniha unsafe-fingerprint
	// behaviour (Patt extra).
	UnsafeFingerprint bool `json:"unsafeFingerprint,omitempty"`

	// Plugin is the Shadowsocks SIP002 plugin string, if any.
	Plugin string `json:"plugin,omitempty"`

	// WireGuard fields; Password holds the private (secret) key and
	// PublicKey the peer public key.
	WgPresharedKey     string `json:"wgPresharedKey,omitempty"`
	WgInterfaceAddress string `json:"wgInterfaceAddress,omitempty"`
	WgReserved         string `json:"wgReserved,omitempty"`
	WgMtu              int    `json:"wgMtu,omitempty"`
	WgDns              string `json:"wgDns,omitempty"`

	// Username is the optional socks/http proxy user (Password holds
	// its password).
	Username string `json:"username,omitempty"`
	// EchConfigList is the TLS ECH config list (ech= in links).
	EchConfigList string `json:"echConfigList,omitempty"`
	// EchOutbound is the raw Xray outbound JSON object dialed for
	// the ECH config query (tlsSettings.echSockopt.dialerProxy).
	EchOutbound string `json:"echOutbound,omitempty"`
	// CustomJSON is the raw outbound JSON for ProtocolCustom.
	CustomJSON string `json:"customJson,omitempty"`

	// Advanced Patt-style fields, persisted in share links and
	// applied by BuildConfig.
	DialMode             string `json:"dialMode,omitempty"`
	TCPUserTimeout       int    `json:"tcpUserTimeout,omitempty"`
	TargetStrategy       string `json:"targetStrategy,omitempty"`
	BrowserDialer        string `json:"browserDialer,omitempty"`
	FinalMask            string `json:"finalMask,omitempty"`
	CurvePreferences     string `json:"curvePreferences,omitempty"`
	SessionResumption    bool   `json:"sessionResumption,omitempty"`
	VerifyPeerCertByName string `json:"verifyPeerCertByName,omitempty"`
	PinnedCA256          string `json:"pinnedCA256,omitempty"`

	// Extra preserves unrecognized share-link query parameters so a
	// round-trip does not silently drop them.
	Extra map[string]string `json:"extra,omitempty"`
	// ExtraJSON preserves unrecognized VMess JSON fields with their
	// original JSON types for the same reason.
	ExtraJSON map[string]json.RawMessage `json:"extraJson,omitempty"`

	// RawLink is the original share link the profile was parsed from.
	RawLink string `json:"rawLink,omitempty"`
}

// Validate checks the fields required to build a config.
func (p *Profile) Validate() error {
	if p.Protocol == ProtocolCustom {
		if _, err := parseCustomOutbound(p.CustomJSON); err != nil {
			return err
		}
		return nil
	}
	if p.Address == "" {
		return fmt.Errorf("xrayprofile: missing server address")
	}
	if p.Port < 1 || p.Port > 65535 {
		return fmt.Errorf("xrayprofile: invalid port %d", p.Port)
	}
	switch p.Protocol {
	case ProtocolVLESS, ProtocolVMess:
		if strings.TrimSpace(p.UUID) == "" {
			return fmt.Errorf("xrayprofile: %s profile missing uuid", p.Protocol)
		}
	case ProtocolTrojan:
		if p.Password == "" {
			return fmt.Errorf("xrayprofile: trojan profile missing password")
		}
	case ProtocolShadowsocks:
		if p.Method == "" || p.Password == "" {
			return fmt.Errorf("xrayprofile: shadowsocks profile missing method or password")
		}
		if err := validateShadowsocksPlugin(p.Plugin); err != nil {
			return err
		}
	case ProtocolSocks, ProtocolHTTP:
		// Address/port checked above; auth is optional.
	case ProtocolWireGuard:
		if p.Password == "" || p.PublicKey == "" {
			return fmt.Errorf("xrayprofile: wireguard profile missing private or public key")
		}
		if p.WgMtu < 0 {
			return fmt.Errorf("xrayprofile: wireguard invalid mtu %d", p.WgMtu)
		}
		if _, err := parseReserved(p.WgReserved); err != nil {
			return err
		}
	default:
		return fmt.Errorf("xrayprofile: unsupported protocol %q", p.Protocol)
	}
	switch p.Security {
	case "", SecurityNone, SecurityTLS, SecurityReality:
	default:
		return fmt.Errorf("xrayprofile: unsupported security %q", p.Security)
	}
	if p.Security == SecurityReality && p.PublicKey == "" {
		return fmt.Errorf("xrayprofile: reality profile missing publicKey (pbk)")
	}
	if p.Protocol == ProtocolWireGuard &&
		(p.Security == SecurityTLS || p.Security == SecurityReality) {
		return fmt.Errorf("xrayprofile: wireguard does not support %s stream security", p.Security)
	}
	return nil
}

// deriveID returns a stable short id for a raw link.
func deriveID(raw string) string {
	sum := sha256.Sum256([]byte(raw))
	return hex.EncodeToString(sum[:8])
}

// defaults fills empty fields with the share-link conventions.
func (p *Profile) defaults() {
	if p.Transport == "" {
		p.Transport = "tcp"
	}
	if p.Security == "" {
		// Trojan links conventionally omit security=tls; absent must
		// not silently become plaintext. An explicit security=none
		// remains available for a deliberately plain endpoint.
		if p.Protocol == ProtocolTrojan {
			p.Security = SecurityTLS
		} else {
			p.Security = SecurityNone
		}
	}
	if p.Protocol == ProtocolVLESS && p.Encryption == "" {
		p.Encryption = "none"
	}
	if p.Protocol == ProtocolVMess && p.SecurityCipher == "" {
		p.SecurityCipher = "auto"
	}
	if p.ID == "" && p.RawLink != "" {
		p.ID = deriveID(p.RawLink)
	}
	if p.Name == "" {
		if p.Protocol == ProtocolCustom {
			p.Name = "Custom"
		} else {
			p.Name = fmt.Sprintf("%s:%d", p.Address, p.Port)
		}
	}
}
