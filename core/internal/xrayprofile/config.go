package xrayprofile

import "encoding/json"

// RoutingMode selects the generated routing rules.
type RoutingMode string

const (
	// RoutingGlobal sends everything through the proxy outbound.
	RoutingGlobal RoutingMode = "global"
	// RoutingBypassLAN sends private/LAN addresses direct.
	RoutingBypassLAN RoutingMode = "bypass-lan"
	// RoutingBypassCNIR is a placeholder rule set sending CN/IR geo
	// destinations direct (needs geoip.dat/geosite.dat beside the core).
	RoutingBypassCNIR RoutingMode = "bypass-cn-ir"
)

// ConfigOptions controls BuildConfig. Zero values get sane defaults:
// socks 10808, no http inbound, listen 127.0.0.1, DNS 1.1.1.1+8.8.8.8,
// global routing, warning log level, mux off, sniffing on, stats on.
type ConfigOptions struct {
	ListenAddress string
	SocksPort     int
	HTTPPort      int // 0 disables the http inbound
	DNSServers    []string
	Routing       RoutingMode
	LogLevel      string
	Mux           bool
	NoSniffing    bool
	NoStats       bool
}

// BuildConfig renders a deterministic Xray JSON config for one profile.
func BuildConfig(p *Profile, opts ConfigOptions) ([]byte, error) {
	if err := p.Validate(); err != nil {
		return nil, err
	}
	if opts.ListenAddress == "" {
		opts.ListenAddress = "127.0.0.1"
	}
	if opts.SocksPort == 0 {
		opts.SocksPort = 10808
	}
	if len(opts.DNSServers) == 0 {
		opts.DNSServers = []string{"1.1.1.1", "8.8.8.8"}
	}
	if opts.Routing == "" {
		opts.Routing = RoutingGlobal
	}
	if opts.LogLevel == "" {
		opts.LogLevel = "warning"
	}

	cfg := config{
		Log:       &logConfig{LogLevel: opts.LogLevel},
		DNS:       &dnsConfig{Servers: opts.DNSServers},
		Inbounds:  buildInbounds(opts),
		Outbounds: buildOutbounds(p, opts),
		Routing:   buildRouting(opts.Routing),
	}
	if !opts.NoStats {
		cfg.Stats = &struct{}{}
		cfg.Policy = &policyConfig{System: systemPolicy{
			StatsInboundUplink:    true,
			StatsInboundDownlink:  true,
			StatsOutboundUplink:   true,
			StatsOutboundDownlink: true,
		}}
	}
	out, err := json.MarshalIndent(cfg, "", "  ")
	if err != nil {
		return nil, err
	}
	return append(out, '\n'), nil
}

type config struct {
	Log       *logConfig     `json:"log,omitempty"`
	DNS       *dnsConfig     `json:"dns,omitempty"`
	Inbounds  []inbound      `json:"inbounds"`
	Outbounds []outbound     `json:"outbounds"`
	Routing   *routingConfig `json:"routing,omitempty"`
	Stats     *struct{}      `json:"stats,omitempty"`
	Policy    *policyConfig  `json:"policy,omitempty"`
}

type logConfig struct {
	LogLevel string `json:"loglevel"`
}

type dnsConfig struct {
	Servers []string `json:"servers"`
}

type inbound struct {
	Tag            string          `json:"tag"`
	Listen         string          `json:"listen"`
	Port           int             `json:"port"`
	Protocol       string          `json:"protocol"`
	Settings       any             `json:"settings,omitempty"`
	Sniffing       *sniffingConfig `json:"sniffing,omitempty"`
	StreamSettings *streamSettings `json:"streamSettings,omitempty"`
}

type sniffingConfig struct {
	Enabled      bool     `json:"enabled"`
	DestOverride []string `json:"destOverride"`
}

func buildInbounds(opts ConfigOptions) []inbound {
	var sniff *sniffingConfig
	if !opts.NoSniffing {
		sniff = &sniffingConfig{Enabled: true, DestOverride: []string{"http", "tls", "quic"}}
	}
	inbounds := []inbound{{
		Tag:      "socks-in",
		Listen:   opts.ListenAddress,
		Port:     opts.SocksPort,
		Protocol: "socks",
		Settings: map[string]any{"auth": "noauth", "udp": true},
		Sniffing: sniff,
	}}
	if opts.HTTPPort > 0 {
		inbounds = append(inbounds, inbound{
			Tag:      "http-in",
			Listen:   opts.ListenAddress,
			Port:     opts.HTTPPort,
			Protocol: "http",
			Sniffing: sniff,
		})
	}
	return inbounds
}

type outbound struct {
	Tag            string          `json:"tag"`
	Protocol       string          `json:"protocol"`
	Settings       any             `json:"settings,omitempty"`
	StreamSettings *streamSettings `json:"streamSettings,omitempty"`
	Mux            *muxConfig      `json:"mux,omitempty"`
}

type muxConfig struct {
	Enabled bool `json:"enabled"`
}

func buildOutbounds(p *Profile, opts ConfigOptions) []outbound {
	proxy := outbound{
		Tag:            "proxy",
		Protocol:       outboundProtocol(p.Protocol),
		Settings:       outboundSettings(p),
		StreamSettings: buildStreamSettings(p),
	}
	if opts.Mux {
		proxy.Mux = &muxConfig{Enabled: true}
	}
	return []outbound{
		proxy,
		{Tag: "direct", Protocol: "freedom"},
		{Tag: "block", Protocol: "blackhole"},
	}
}

func outboundProtocol(proto Protocol) string {
	if proto == ProtocolShadowsocks {
		return "shadowsocks"
	}
	return string(proto)
}

func outboundSettings(p *Profile) any {
	switch p.Protocol {
	case ProtocolVLESS:
		encryption := p.Encryption
		if encryption == "" {
			encryption = "none"
		}
		return map[string]any{"vnext": []any{map[string]any{
			"address": p.Address,
			"port":    p.Port,
			"users": []any{map[string]any{
				"id":         p.UUID,
				"encryption": encryption,
				"flow":       p.Flow,
			}},
		}}}
	case ProtocolVMess:
		cipher := p.SecurityCipher
		if cipher == "" {
			cipher = "auto"
		}
		return map[string]any{"vnext": []any{map[string]any{
			"address": p.Address,
			"port":    p.Port,
			"users": []any{map[string]any{
				"id":       p.UUID,
				"alterId":  p.AlterID,
				"security": cipher,
			}},
		}}}
	case ProtocolTrojan:
		return map[string]any{"servers": []any{map[string]any{
			"address":  p.Address,
			"port":     p.Port,
			"password": p.Password,
		}}}
	case ProtocolShadowsocks:
		return map[string]any{"servers": []any{map[string]any{
			"address":  p.Address,
			"port":     p.Port,
			"method":   p.Method,
			"password": p.Password,
		}}}
	}
	return nil
}

type streamSettings struct {
	Network             string           `json:"network"`
	Security            string           `json:"security,omitempty"`
	TLSSettings         *tlsSettings     `json:"tlsSettings,omitempty"`
	RealitySettings     *realitySettings `json:"realitySettings,omitempty"`
	TCPSettings         any              `json:"tcpSettings,omitempty"`
	WSSettings          any              `json:"wsSettings,omitempty"`
	GRPCSettings        any              `json:"grpcSettings,omitempty"`
	HTTPUpgradeSettings any              `json:"httpupgradeSettings,omitempty"`
	XHTTPSettings       any              `json:"xhttpSettings,omitempty"`
	KCPSettings         any              `json:"kcpSettings,omitempty"`
	HTTPSettings        any              `json:"httpSettings,omitempty"`
}

type tlsSettings struct {
	ServerName    string   `json:"serverName,omitempty"`
	ALPN          []string `json:"alpn,omitempty"`
	Fingerprint   string   `json:"fingerprint,omitempty"`
	AllowInsecure bool     `json:"allowInsecure,omitempty"`
	CipherSuites  string   `json:"cipherSuites,omitempty"`
}

type realitySettings struct {
	ServerName   string `json:"serverName,omitempty"`
	Fingerprint  string `json:"fingerprint,omitempty"`
	PublicKey    string `json:"publicKey"`
	ShortID      string `json:"shortId,omitempty"`
	SpiderX      string `json:"spiderX,omitempty"`
	CipherSuites string `json:"cipherSuites,omitempty"`
}

func buildStreamSettings(p *Profile) *streamSettings {
	network := p.Transport
	if network == "" {
		network = "tcp"
	}
	ss := &streamSettings{Network: network}

	security := p.Security
	if security == "" {
		security = SecurityNone
	}
	// Trojan defaults to TLS in most panels when security is absent;
	// share links normally state it explicitly, so only honour explicit.
	ss.Security = string(security)
	fingerprint := p.Fingerprint
	if p.UnsafeFingerprint {
		// patterniha core convention; wired fully in package 6.
		fingerprint = "unsafe"
	}
	switch security {
	case SecurityTLS:
		ss.TLSSettings = &tlsSettings{
			ServerName:    p.SNI,
			ALPN:          p.ALPN,
			Fingerprint:   fingerprint,
			AllowInsecure: p.AllowInsecure,
			CipherSuites:  p.CipherSuites,
		}
	case SecurityReality:
		ss.RealitySettings = &realitySettings{
			ServerName:   p.SNI,
			Fingerprint:  fingerprint,
			PublicKey:    p.PublicKey,
			ShortID:      p.ShortID,
			SpiderX:      p.SpiderX,
			CipherSuites: p.CipherSuites,
		}
	}

	switch network {
	case "tcp":
		if p.HeaderType == "http" {
			host := p.Host
			if host == "" {
				host = p.Address
			}
			path := p.Path
			if path == "" {
				path = "/"
			}
			ss.TCPSettings = map[string]any{"header": map[string]any{
				"type": "http",
				"request": map[string]any{
					"path":    []string{path},
					"headers": map[string]any{"Host": []string{host}},
				},
			}}
		}
	case "ws":
		ws := map[string]any{"path": pathOrRoot(p.Path)}
		if p.Host != "" {
			ws["headers"] = map[string]any{"Host": p.Host}
		}
		ss.WSSettings = ws
	case "grpc":
		ss.GRPCSettings = map[string]any{
			"serviceName": firstNonEmpty(p.ServiceName, p.Path),
			"authority":   p.Host,
		}
	case "httpupgrade":
		hu := map[string]any{"path": pathOrRoot(p.Path)}
		if p.Host != "" {
			hu["host"] = p.Host
		}
		ss.HTTPUpgradeSettings = hu
	case "xhttp":
		xh := map[string]any{"path": pathOrRoot(p.Path)}
		if p.Host != "" {
			xh["host"] = p.Host
		}
		if p.Mode != "" {
			xh["mode"] = p.Mode
		}
		ss.XHTTPSettings = xh
	case "kcp":
		kcp := map[string]any{}
		if p.Seed != "" {
			kcp["seed"] = p.Seed
		}
		if p.HeaderType != "" && p.HeaderType != "none" {
			kcp["header"] = map[string]any{"type": p.HeaderType}
		}
		ss.KCPSettings = kcp
	case "http":
		h := map[string]any{"path": pathOrRoot(p.Path)}
		if p.Host != "" {
			h["host"] = []string{p.Host}
		}
		ss.HTTPSettings = h
	}
	return ss
}

func pathOrRoot(path string) string {
	if path == "" {
		return "/"
	}
	return path
}

func firstNonEmpty(values ...string) string {
	for _, v := range values {
		if v != "" {
			return v
		}
	}
	return ""
}

type routingConfig struct {
	DomainStrategy string        `json:"domainStrategy"`
	Rules          []routingRule `json:"rules"`
}

type routingRule struct {
	Type        string   `json:"type"`
	OutboundTag string   `json:"outboundTag"`
	IP          []string `json:"ip,omitempty"`
	Domain      []string `json:"domain,omitempty"`
}

func buildRouting(mode RoutingMode) *routingConfig {
	r := &routingConfig{DomainStrategy: "AsIs", Rules: []routingRule{}}
	switch mode {
	case RoutingGlobal:
		// Everything falls through to the first outbound (proxy).
	case RoutingBypassLAN:
		r.Rules = append(r.Rules, routingRule{
			Type: "field", OutboundTag: "direct", IP: []string{"geoip:private"},
		})
	case RoutingBypassCNIR:
		// Placeholder geo rule set; refined with real geo data in pkg 6.
		r.DomainStrategy = "IPIfNonMatch"
		r.Rules = append(r.Rules,
			routingRule{Type: "field", OutboundTag: "direct", IP: []string{"geoip:private", "geoip:cn", "geoip:ir"}},
			routingRule{Type: "field", OutboundTag: "direct", Domain: []string{"geosite:cn", "domain:ir"}},
		)
	default:
		// Unknown mode: treat as global rather than failing config build.
	}
	return r
}

type policyConfig struct {
	System systemPolicy `json:"system"`
}

type systemPolicy struct {
	StatsInboundUplink    bool `json:"statsInboundUplink"`
	StatsInboundDownlink  bool `json:"statsInboundDownlink"`
	StatsOutboundUplink   bool `json:"statsOutboundUplink"`
	StatsOutboundDownlink bool `json:"statsOutboundDownlink"`
}
