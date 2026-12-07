package xrayprofile

import (
	"encoding/json"
	"fmt"
	"net"
	"net/url"
	"strings"
)

// RoutingMode selects the generated routing rules.
type RoutingMode string

const (
	// RoutingGlobal sends everything through the proxy outbound.
	RoutingGlobal RoutingMode = "global"
	// RoutingBypassLAN sends private/LAN addresses direct.
	RoutingBypassLAN RoutingMode = "bypass-lan"
	// RoutingBypassCNIR sends CN/IR destinations direct by explicit
	// domain rules (no geoip.dat/geosite.dat needed; see buildRouting).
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
	for _, server := range opts.DNSServers {
		if err := ValidateDNSServer(server); err != nil {
			return nil, err
		}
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
	TargetStrategy string          `json:"targetStrategy,omitempty"`
	Settings       any             `json:"settings,omitempty"`
	StreamSettings *streamSettings `json:"streamSettings,omitempty"`
	Mux            *muxConfig      `json:"mux,omitempty"`

	// raw, when set, is marshaled verbatim (custom JSON profiles).
	raw map[string]any
}

func (o outbound) MarshalJSON() ([]byte, error) {
	if o.raw != nil {
		return json.Marshal(o.raw)
	}
	type plain outbound
	return json.Marshal(plain(o))
}

type muxConfig struct {
	Enabled bool `json:"enabled"`
}

func buildOutbounds(p *Profile, opts ConfigOptions) []outbound {
	if p.Protocol == ProtocolCustom {
		// The user's raw outbound, verbatim except the tag routing
		// and delay tests address it by.
		raw, _ := parseCustomOutbound(p.CustomJSON)
		raw["tag"] = "proxy"
		return []outbound{
			{Tag: "proxy", Protocol: raw["protocol"].(string), Settings: raw["settings"], raw: raw},
			{Tag: "direct", Protocol: "freedom"},
			{Tag: "block", Protocol: "blackhole"},
		}
	}
	proxy := outbound{
		Tag:      "proxy",
		Protocol: outboundProtocol(p.Protocol),
		Settings: outboundSettings(p),
	}
	if p.TargetStrategy != "" && !strings.EqualFold(p.TargetStrategy, "AsIs") {
		proxy.TargetStrategy = p.TargetStrategy
	}
	if p.Protocol != ProtocolSocks && p.Protocol != ProtocolHTTP {
		proxy.StreamSettings = buildStreamSettings(p)
	} else if p.DialMode != "" || p.TCPUserTimeout > 0 || p.FinalMask != "" {
		// Socks/http outbounds have no transport, but sockopt and
		// finalmask still apply (Patt behaviour).
		proxy.StreamSettings = &streamSettings{}
		applySockoptFinalMask(proxy.StreamSettings, p)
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
	case ProtocolSocks, ProtocolHTTP:
		server := map[string]any{"address": p.Address, "port": p.Port}
		if p.Username != "" {
			server["users"] = []any{map[string]any{
				"user": p.Username,
				"pass": p.Password,
			}}
		}
		return map[string]any{"servers": []any{server}}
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
	Sockopt             *sockoptSettings `json:"sockopt,omitempty"`
	Finalmask           json.RawMessage  `json:"finalmask,omitempty"`
}

type sockoptSettings struct {
	DialMode       string `json:"dialMode,omitempty"`
	TCPUserTimeout int    `json:"tcpUserTimeout,omitempty"`
}

func applySockoptFinalMask(ss *streamSettings, p *Profile) {
	if p.DialMode != "" || p.TCPUserTimeout > 0 {
		ss.Sockopt = &sockoptSettings{DialMode: p.DialMode, TCPUserTimeout: p.TCPUserTimeout}
	}
	if strings.TrimSpace(p.FinalMask) != "" && json.Valid([]byte(p.FinalMask)) {
		ss.Finalmask = json.RawMessage(p.FinalMask)
	}
}

type tlsSettings struct {
	ServerName                string   `json:"serverName,omitempty"`
	ALPN                      []string `json:"alpn,omitempty"`
	Fingerprint               string   `json:"fingerprint,omitempty"`
	AllowInsecure             bool     `json:"allowInsecure,omitempty"`
	CipherSuites              string   `json:"cipherSuites,omitempty"`
	EchConfigList             string   `json:"echConfigList,omitempty"`
	CurvePreferences          []string `json:"curvePreferences,omitempty"`
	EnableSessionResumption   bool     `json:"enableSessionResumption,omitempty"`
	VerifyPeerCertByName      string   `json:"verifyPeerCertByName,omitempty"`
	PinnedPeerCertChainSHA256 string   `json:"pinnedPeerCertificateChainSha256,omitempty"`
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
			ServerName:                p.SNI,
			ALPN:                      p.ALPN,
			Fingerprint:               fingerprint,
			AllowInsecure:             p.AllowInsecure,
			CipherSuites:              p.CipherSuites,
			EchConfigList:             p.EchConfigList,
			CurvePreferences:          splitList(p.CurvePreferences),
			EnableSessionResumption:   p.SessionResumption,
			VerifyPeerCertByName:      p.VerifyPeerCertByName,
			PinnedPeerCertChainSHA256: p.PinnedCA256,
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
		if p.BrowserDialer != "" {
			ws["browserDialer"] = p.BrowserDialer
		}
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
		if p.BrowserDialer != "" {
			xh["browserDialer"] = p.BrowserDialer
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
	applySockoptFinalMask(ss, p)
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

// ValidateDNSServer checks one remote-DNS entry the way Xray accepts
// it: an IP address, a hostname, or an https:// DNS-over-HTTPS URL.
func ValidateDNSServer(server string) error {
	server = strings.TrimSpace(server)
	if server == "" || len(server) > 512 || strings.ContainsAny(server, " \t\r\n") {
		return fmt.Errorf("remote DNS %q is not usable", server)
	}
	if strings.Contains(server, "://") {
		u, err := url.Parse(server)
		if err != nil || u.Scheme != "https" || u.Host == "" {
			return fmt.Errorf("remote DNS %q must be an IP, a hostname, or an https:// DoH URL", server)
		}
		return nil
	}
	if net.ParseIP(server) != nil {
		return nil
	}
	for _, label := range strings.Split(server, ".") {
		if label == "" || len(label) > 63 || strings.HasPrefix(label, "-") || strings.HasSuffix(label, "-") {
			return fmt.Errorf("remote DNS %q is not a hostname", server)
		}
		for _, r := range label {
			if !(r >= 'a' && r <= 'z' || r >= 'A' && r <= 'Z' || r >= '0' && r <= '9' || r == '-') {
				return fmt.Errorf("remote DNS %q is not a hostname", server)
			}
		}
	}
	return nil
}

// privateCIDRs is geoip:private spelled out: the embedded core ships
// without geoip.dat/geosite.dat (nothing in CI fetches them, and the
// Android library could not carry them beside the core anyway), so
// every routing rule here is explicit.
var privateCIDRs = []string{
	"0.0.0.0/8", "10.0.0.0/8", "100.64.0.0/10", "127.0.0.0/8",
	"169.254.0.0/16", "172.16.0.0/12", "192.0.0.0/24", "192.0.2.0/24",
	"192.88.99.0/24", "192.168.0.0/16", "198.51.100.0/24",
	"198.18.0.0/15", "203.0.113.0/24", "224.0.0.0/4", "240.0.0.0/4",
	"255.255.255.255/32",
	"::1/128", "64:ff9b::/96", "100::/64", "2001::/32",
	"2001:10::/28", "2001:db8::/32", "fc00::/7", "fe80::/10",
	"ff00::/8",
}

// bypassCNIRDomains is the no-geo-data stand-in for geosite:cn +
// geosite:ir: the two country TLDs plus the large CN/IR services that
// live on other TLDs. Destinations reached by raw CN/IR IP (no name)
// are not covered; that needs geoip data, which we do not bundle.
var bypassCNIRDomains = []string{
	"domain:ir", "domain:cn",
	// Iran, off-TLD.
	"domain:aparat.com", "domain:digikala.com", "domain:snappfood.com",
	// China, off-TLD.
	"domain:qq.com", "domain:baidu.com", "domain:alibaba.com",
	"domain:alicdn.com", "domain:taobao.com", "domain:tmall.com",
	"domain:jd.com", "domain:bilibili.com", "domain:weibo.com",
	"domain:zhihu.com", "domain:csdn.net", "domain:163.com",
	"domain:126.com", "domain:sohu.com", "domain:sina.com",
	"domain:wechat.com", "domain:tencent.com", "domain:bytedance.com",
	"domain:douyin.com", "domain:kuaishou.com", "domain:pinduoduo.com",
	"domain:alipay.com", "domain:amap.com", "domain:iqiyi.com",
	"domain:youku.com", "domain:mi.com", "domain:huawei.com",
}

func buildRouting(mode RoutingMode) *routingConfig {
	r := &routingConfig{DomainStrategy: "AsIs", Rules: []routingRule{}}
	switch mode {
	case RoutingGlobal:
		// Everything falls through to the first outbound (proxy).
	case RoutingBypassLAN:
		r.Rules = append(r.Rules, routingRule{
			Type: "field", OutboundTag: "direct", IP: privateCIDRs,
		})
	case RoutingBypassCNIR:
		// Names are matched first (sniffing/socks carry them); the
		// IPIfNonMatch pass then catches LAN/private addresses.
		r.DomainStrategy = "IPIfNonMatch"
		r.Rules = append(r.Rules,
			routingRule{Type: "field", OutboundTag: "direct", Domain: bypassCNIRDomains},
			routingRule{Type: "field", OutboundTag: "direct", IP: privateCIDRs},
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
