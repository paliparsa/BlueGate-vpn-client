package xrayprofile

import (
	"encoding/json"
	"fmt"
	"net"
	"net/url"
	"strconv"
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
// socks 10808, no http inbound, listen 127.0.0.1, DoH 1.1.1.1+8.8.8.8,
// global routing, warning log level, mux off, sniffing on, stats on.
type ConfigOptions struct {
	ListenAddress      string
	SocksPort          int
	HTTPPort           int // 0 disables the http inbound
	DNSServers         []string
	DNSDirect          string
	DNSBootstrap       string
	DNSHosts           map[string]string
	DNSQueryStrategy   string
	DNSParallel        bool
	DNSServeStale      bool
	Routing            RoutingMode
	Rules              []RoutingRule
	LogLevel           string
	DomainStrategy     string
	Mux                bool
	MuxConcurrency     int
	MuxXudpConcurrency int
	MuxXudpProxyUDP443 string
	NoSniffing         bool
	SniffDestOverride  []string
	SniffRouteOnly     bool
	// Global fragment (package 8): a finalmask tcp fragment on
	// every proxy outbound that dials directly. A profile's own
	// finalMask wins; WireGuard/custom/kcp/xdrive are skipped.
	Fragment         bool
	FragmentPackets  string
	FragmentLength   string
	FragmentInterval string
	FragmentMaxSplit int
	NoStats          bool
	// Policy group (package 4): when PolicyProfiles holds 2+ profiles
	// they become balancer outbounds (proxy-0, proxy-1, ...) picked by
	// PolicyStrategy (leastPing, leastLoad, or random) with Xray's
	// observatory probing them, so a dead member fails over live.
	// The single profile argument stays the fallback/status profile.
	PolicyProfiles []*Profile
	PolicyStrategy string
	// Proxy chain (package 7): 2+ profiles in order; traffic enters
	// the first and exits the last. Each later outbound dials
	// through the previous one (sockopt.dialerProxy). Takes
	// precedence over a policy group when both are set.
	ChainProfiles []*Profile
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
		opts.DNSServers = []string{"https://1.1.1.1/dns-query", "https://8.8.8.8/dns-query"}
	}
	for _, server := range opts.DNSServers {
		if err := ValidateDNSServer(server); err != nil {
			return nil, err
		}
	}
	for _, server := range []string{opts.DNSDirect, opts.DNSBootstrap} {
		if server != "" {
			if err := ValidateDNSServer(server); err != nil {
				return nil, err
			}
		}
	}
	if err := ValidateDNSHosts(opts.DNSHosts); err != nil {
		return nil, err
	}
	switch opts.DNSQueryStrategy {
	case "", "UseIP", "UseIPv4", "UseIPv6":
	default:
		return nil, fmt.Errorf("dns query strategy %q is not usable", opts.DNSQueryStrategy)
	}
	if opts.Routing == "" {
		opts.Routing = RoutingGlobal
	}
	if err := ValidateRoutingRules(opts.Rules); err != nil {
		return nil, err
	}
	switch opts.PolicyStrategy {
	case "", "leastPing", "leastLoad", "random":
	default:
		return nil, fmt.Errorf("policy strategy %q is not usable", opts.PolicyStrategy)
	}
	if len(opts.PolicyProfiles) == 1 {
		return nil, fmt.Errorf("policy group needs at least two profiles")
	}
	if len(opts.ChainProfiles) == 1 {
		return nil, fmt.Errorf("proxy chain needs at least two profiles")
	}
	for _, member := range opts.PolicyProfiles {
		if member == nil {
			return nil, fmt.Errorf("policy group has an empty profile")
		}
		if err := member.Validate(); err != nil {
			return nil, err
		}
	}
	for _, member := range opts.ChainProfiles {
		if member == nil {
			return nil, fmt.Errorf("proxy chain has an empty profile")
		}
		if err := member.Validate(); err != nil {
			return nil, err
		}
	}
	if err := validateCoreSettings(opts); err != nil {
		return nil, err
	}
	if opts.LogLevel == "" {
		opts.LogLevel = "warning"
	}

	group := len(opts.PolicyProfiles) >= 2 && len(opts.ChainProfiles) < 2
	cfg := config{
		Log:       &logConfig{LogLevel: opts.LogLevel},
		DNS:       buildDNS(opts),
		Inbounds:  buildInbounds(opts),
		Outbounds: buildOutbounds(p, opts),
		Routing:   buildRouting(opts.Routing, opts.Rules, group, opts.PolicyStrategy, opts.DomainStrategy),
	}
	if group {
		strategy := opts.PolicyStrategy
		if strategy == "" {
			strategy = "leastPing"
		}
		if strategy == "leastLoad" {
			cfg.BurstObservatory = &burstObservatoryConfig{
				SubjectSelector: []string{"proxy-"},
				PingConfig: burstPingConfig{
					Destination: "http://www.gstatic.com/generate_204",
					Interval:    "30s", Sampling: 3, Timeout: "5s",
				},
			}
		} else {
			cfg.Observatory = &observatoryConfig{
				SubjectSelector:   []string{"proxy-"},
				ProbeURL:          "http://www.gstatic.com/generate_204",
				ProbeInterval:     "30s",
				EnableConcurrency: true,
			}
		}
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
	Log              *logConfig              `json:"log,omitempty"`
	DNS              *dnsConfig              `json:"dns,omitempty"`
	Inbounds         []inbound               `json:"inbounds"`
	Outbounds        []outbound              `json:"outbounds"`
	Routing          *routingConfig          `json:"routing,omitempty"`
	Stats            *struct{}               `json:"stats,omitempty"`
	Policy           *policyConfig           `json:"policy,omitempty"`
	Observatory      *observatoryConfig      `json:"observatory,omitempty"`
	BurstObservatory *burstObservatoryConfig `json:"burstObservatory,omitempty"`
}

type observatoryConfig struct {
	SubjectSelector   []string `json:"subjectSelector"`
	ProbeURL          string   `json:"probeUrl"`
	ProbeInterval     string   `json:"probeInterval"`
	EnableConcurrency bool     `json:"enableConcurrency"`
}

type burstObservatoryConfig struct {
	SubjectSelector []string        `json:"subjectSelector"`
	PingConfig      burstPingConfig `json:"pingConfig"`
}

type burstPingConfig struct {
	Destination string `json:"destination"`
	Interval    string `json:"interval"`
	Sampling    int    `json:"sampling"`
	Timeout     string `json:"timeout"`
}

type logConfig struct {
	LogLevel string `json:"loglevel"`
}

type dnsConfig struct {
	Servers             []any             `json:"servers"`
	Hosts               map[string]string `json:"hosts,omitempty"`
	QueryStrategy       string            `json:"queryStrategy,omitempty"`
	ServeStale          bool              `json:"serveStale,omitempty"`
	EnableParallelQuery bool              `json:"enableParallelQuery,omitempty"`
}

// validateCoreSettings checks the package-8 core settings the way
// the app validates them, so a bad value fails the build instead
// of the core rejecting the whole config at start.
func validateCoreSettings(opts ConfigOptions) error {
	switch opts.LogLevel {
	case "", "debug", "info", "warning", "error", "none":
	default:
		return fmt.Errorf("log level %q is not usable", opts.LogLevel)
	}
	switch opts.DomainStrategy {
	case "", "AsIs", "IPIfNonMatch", "IPOnDemand":
	default:
		return fmt.Errorf("domain strategy %q is not usable", opts.DomainStrategy)
	}
	if opts.MuxConcurrency < 0 || opts.MuxConcurrency > 1024 ||
		opts.MuxXudpConcurrency < 0 || opts.MuxXudpConcurrency > 1024 {
		return fmt.Errorf("mux concurrency is out of range")
	}
	switch opts.MuxXudpProxyUDP443 {
	case "", "reject", "allow", "skip":
	default:
		return fmt.Errorf("mux xudpProxyUDP443 %q is not usable", opts.MuxXudpProxyUDP443)
	}
	for _, dest := range opts.SniffDestOverride {
		switch dest {
		case "http", "tls", "quic", "fakedns":
		default:
			return fmt.Errorf("sniffing destOverride %q is not usable", dest)
		}
	}
	if opts.Fragment {
		if err := validateFragmentPackets(opts.FragmentPackets); err != nil {
			return err
		}
		if err := validateFragmentRange("length", opts.FragmentLength, 1, 10000); err != nil {
			return err
		}
		if err := validateFragmentRange("interval", opts.FragmentInterval, 0, 1000); err != nil {
			return err
		}
		if opts.FragmentMaxSplit < 0 || opts.FragmentMaxSplit > 1000 {
			return fmt.Errorf("fragment maxSplit is out of range")
		}
	}
	return nil
}

func validateFragmentPackets(packets string) error {
	if packets == "tlshello" {
		return nil
	}
	parts := strings.Split(packets, "-")
	if len(parts) != 2 {
		return fmt.Errorf("fragment packets %q is not usable", packets)
	}
	lo, errLo := strconv.Atoi(parts[0])
	hi, errHi := strconv.Atoi(parts[1])
	if errLo != nil || errHi != nil || lo < 1 || hi < lo || hi > 100 {
		return fmt.Errorf("fragment packets %q is not usable", packets)
	}
	return nil
}

// validateFragmentRange accepts "n" or "lo-hi" within [min, max].
func validateFragmentRange(name, value string, min, max int) error {
	parts := strings.Split(strings.TrimSpace(value), "-")
	if len(parts) > 2 {
		return fmt.Errorf("fragment %s %q is not usable", name, value)
	}
	lo, err := strconv.Atoi(strings.TrimSpace(parts[0]))
	if err != nil || lo < min || lo > max {
		return fmt.Errorf("fragment %s %q is not usable", name, value)
	}
	if len(parts) == 2 {
		hi, err := strconv.Atoi(strings.TrimSpace(parts[1]))
		if err != nil || hi < lo || hi > max {
			return fmt.Errorf("fragment %s %q is not usable", name, value)
		}
	}
	return nil
}

// buildDNS renders remote (proxy) DNS first, then the direct DNS
// scoped to direct-routed domains when rules name any, then the
// bootstrap DNS scoped to resolving the remote DoH hostname. A
// direct/bootstrap server with no scope is omitted rather than
// appended as a plain fallback every domain could leak to.
func buildDNS(opts ConfigOptions) *dnsConfig {
	servers := make([]any, 0, len(opts.DNSServers)+2)
	for _, s := range opts.DNSServers {
		servers = append(servers, s)
	}
	if opts.DNSDirect != "" {
		var domains []string
		for _, r := range opts.Rules {
			if r.IsEnabled() && strings.TrimSpace(r.Outbound) == "direct" {
				for _, domain := range r.Domain {
					if domain = strings.TrimSpace(domain); domain != "" {
						domains = append(domains, domain)
					}
				}
			}
		}
		if opts.Routing == RoutingBypassCNIR {
			domains = append(domains, "domain:ir", "domain:cn")
		}
		if len(domains) > 0 {
			servers = append(servers, map[string]any{"address": opts.DNSDirect, "domains": domains, "skipFallback": true})
		}
	}
	if opts.DNSBootstrap != "" {
		host := ""
		for _, s := range opts.DNSServers {
			if u, err := url.Parse(s); err == nil && u.Scheme == "https" && net.ParseIP(u.Hostname()) == nil {
				host = u.Hostname()
				break
			}
		}
		if host != "" {
			servers = append(servers, map[string]any{"address": opts.DNSBootstrap, "domains": []string{"full:" + host}, "skipFallback": true})
		}
	}
	return &dnsConfig{
		Servers: servers, Hosts: opts.DNSHosts,
		QueryStrategy: opts.DNSQueryStrategy,
		ServeStale:    opts.DNSServeStale, EnableParallelQuery: opts.DNSParallel,
	}
}

// ValidateDNSHosts checks host mappings: domain -> IP.
func ValidateDNSHosts(hosts map[string]string) error {
	if len(hosts) > 200 {
		return fmt.Errorf("too many dns hosts")
	}
	for domain, ip := range hosts {
		if err := ValidateDNSServer(domain); err != nil || strings.Contains(domain, "://") {
			return fmt.Errorf("dns host %q is not a domain", domain)
		}
		if net.ParseIP(strings.TrimSpace(ip)) == nil {
			return fmt.Errorf("dns host %q does not map to an IP", domain)
		}
	}
	return nil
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
	RouteOnly    bool     `json:"routeOnly,omitempty"`
}

func buildInbounds(opts ConfigOptions) []inbound {
	var sniff *sniffingConfig
	if !opts.NoSniffing {
		dest := opts.SniffDestOverride
		if len(dest) == 0 {
			dest = []string{"http", "tls", "quic"}
		}
		sniff = &sniffingConfig{Enabled: true, DestOverride: dest, RouteOnly: opts.SniffRouteOnly}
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
	Enabled         bool   `json:"enabled"`
	Concurrency     int    `json:"concurrency,omitempty"`
	XudpConcurrency int    `json:"xudpConcurrency,omitempty"`
	XudpProxyUDP443 string `json:"xudpProxyUDP443,omitempty"`
}

// parseShadowsocksPlugin reads a SIP002 plugin string:
// name;key=value;flag, with backslash escaping for ; = and \.
func parseShadowsocksPlugin(plugin string) (string, map[string]string, error) {
	var parts []string
	var current strings.Builder
	escaped := false
	for _, r := range strings.TrimSpace(plugin) {
		switch {
		case escaped:
			current.WriteRune(r)
			escaped = false
		case r == '\\':
			escaped = true
		case r == ';':
			parts = append(parts, current.String())
			current.Reset()
		default:
			current.WriteRune(r)
		}
	}
	if escaped {
		current.WriteRune('\\')
	}
	parts = append(parts, current.String())
	if len(parts) == 0 || strings.TrimSpace(parts[0]) == "" {
		return "", nil, fmt.Errorf("xrayprofile: shadowsocks plugin is empty")
	}
	opts := map[string]string{}
	for _, part := range parts[1:] {
		part = strings.TrimSpace(part)
		if part == "" {
			continue
		}
		key, value, found := strings.Cut(part, "=")
		key = strings.ToLower(strings.TrimSpace(key))
		if !found {
			value = "true"
		}
		opts[key] = strings.TrimSpace(value)
	}
	return strings.ToLower(strings.TrimSpace(parts[0])), opts, nil
}

func validateShadowsocksPlugin(plugin string) error {
	if strings.TrimSpace(plugin) == "" {
		return nil
	}
	name, opts, err := parseShadowsocksPlugin(plugin)
	if err != nil {
		return err
	}
	switch name {
	case "obfs-local", "simple-obfs":
		if !strings.EqualFold(opts["obfs"], "http") {
			return fmt.Errorf("xrayprofile: shadowsocks plugin %q mode %q is not supported", name, opts["obfs"])
		}
		for key := range opts {
			if key != "obfs" && key != "obfs-host" {
				return fmt.Errorf("xrayprofile: shadowsocks plugin %q option %q is not supported", name, key)
			}
		}
	case "v2ray-plugin":
		switch strings.ToLower(opts["mode"]) {
		case "", "websocket", "ws":
		default:
			return fmt.Errorf("xrayprofile: shadowsocks plugin %q mode %q is not supported", name, opts["mode"])
		}
		for key := range opts {
			switch key {
			case "mode", "host", "path", "tls":
			default:
				return fmt.Errorf("xrayprofile: shadowsocks plugin %q option %q is not supported", name, key)
			}
		}
	default:
		return fmt.Errorf("xrayprofile: shadowsocks plugin %q is not supported", name)
	}
	return nil
}

// effectiveProfile translates a Shadowsocks SIP002 plugin into the
// Xray transport it stands for. Xray has no plugin field: obfs-local
// http is a TCP HTTP header, v2ray-plugin is WebSocket (optionally
// TLS). Unsupported plugins were rejected by Validate.
func effectiveProfile(p *Profile) *Profile {
	if p.Protocol != ProtocolShadowsocks || strings.TrimSpace(p.Plugin) == "" {
		return p
	}
	name, opts, err := parseShadowsocksPlugin(p.Plugin)
	if err != nil {
		return p
	}
	clone := *p
	switch name {
	case "obfs-local", "simple-obfs":
		// An explicit non-TCP transport already states the wire
		// shape; the plugin only supplies it when none was given.
		if clone.Transport != "" && clone.Transport != "tcp" {
			return p
		}
		clone.Transport = "tcp"
		clone.HeaderType = "http"
		if host := opts["obfs-host"]; host != "" {
			clone.Host = host
		}
		if clone.Path == "" {
			clone.Path = "/"
		}
	case "v2ray-plugin":
		if clone.Transport != "" && clone.Transport != "tcp" &&
			clone.Transport != "ws" {
			return p
		}
		clone.Transport = "ws"
		if host := opts["host"]; host != "" {
			clone.Host = host
		}
		if path := opts["path"]; path != "" {
			clone.Path = path
		}
		if _, tls := opts["tls"]; tls {
			clone.Security = SecurityTLS
			if clone.SNI == "" {
				clone.SNI = clone.Host
			}
		}
	}
	return &clone
}

func buildOutbounds(p *Profile, opts ConfigOptions) []outbound {
	if len(opts.ChainProfiles) >= 2 {
		chain := opts.ChainProfiles
		tag := func(i int) string {
			if i == len(chain)-1 {
				return "proxy"
			}
			return fmt.Sprintf("chain-%d", i)
		}
		// The exit (last) outbound first: routing falls through to
		// it, and it dials through the previous member, and so on
		// back to the first, which dials directly.
		var outbounds []outbound
		for i := len(chain) - 1; i >= 0; i-- {
			memberOpts := opts
			if i > 0 {
				// Only the first hop dials directly; fragmenting
				// inner hops would just chop tunnelled bytes.
				memberOpts.Fragment = false
			}
			built := buildProxyOutbound(chain[i], memberOpts, tag(i))
			if i > 0 {
				setDialerProxy(&built[0], tag(i-1))
			}
			outbounds = append(outbounds, built...)
		}
		return appendDirectBlock(outbounds)
	}
	if len(opts.PolicyProfiles) >= 2 {
		outbounds := make([]outbound, 0, len(opts.PolicyProfiles)+2)
		for i, member := range opts.PolicyProfiles {
			outbounds = append(outbounds, buildProxyOutbound(member, opts, fmt.Sprintf("proxy-%d", i))...)
		}
		return append(outbounds,
			outbound{Tag: "direct", Protocol: "freedom"},
			outbound{Tag: "block", Protocol: "blackhole"})
	}
	return buildProxyOutbound(p, opts, "proxy")
}

// appendDirectBlock guarantees the direct/block outbounds routing
// rules and presets reference, exactly once.
func appendDirectBlock(outbounds []outbound) []outbound {
	have := map[string]bool{}
	for _, o := range outbounds {
		have[o.Tag] = true
	}
	if !have["direct"] {
		outbounds = append(outbounds, outbound{Tag: "direct", Protocol: "freedom"})
	}
	if !have["block"] {
		outbounds = append(outbounds, outbound{Tag: "block", Protocol: "blackhole"})
	}
	return outbounds
}

// buildProxyOutbound renders one profile's outbound under tag, plus
// direct/block (and any ECH outbound) for the single-profile shape;
// group members return just their own outbound (plus ECH).
func buildProxyOutbound(p *Profile, opts ConfigOptions, tag string) []outbound {
	p = effectiveProfile(p)
	if p.Protocol == ProtocolCustom {
		// The user's raw outbound, verbatim except the tag routing
		// and delay tests address it by.
		raw, _ := parseCustomOutbound(p.CustomJSON)
		flattenLegacyOutbound(raw)
		raw["tag"] = tag
		out := []outbound{
			{Tag: tag, Protocol: raw["protocol"].(string), Settings: raw["settings"], raw: raw},
		}
		if tag == "proxy" {
			out = append(out,
				outbound{Tag: "direct", Protocol: "freedom"},
				outbound{Tag: "block", Protocol: "blackhole"})
		}
		return out
	}
	proxy := outbound{
		Tag:      tag,
		Protocol: outboundProtocol(p.Protocol),
		Settings: outboundSettings(p),
	}
	if p.TargetStrategy != "" && !strings.EqualFold(p.TargetStrategy, "AsIs") {
		proxy.TargetStrategy = p.TargetStrategy
	}
	if p.Protocol != ProtocolWireGuard &&
		(p.Protocol != ProtocolSocks && p.Protocol != ProtocolHTTP ||
			p.Security == SecurityTLS || p.Security == SecurityReality ||
			p.Transport != "" && p.Transport != "tcp") {
		// SOCKS/HTTP normally dial plain TCP, but an explicit
		// security/transport in the link is real stream settings
		// and must not be silently dropped.
		proxy.StreamSettings = buildStreamSettings(p)
	} else if p.DialMode != "" || p.TCPUserTimeout > 0 || p.FinalMask != "" {
		// Socks/http/wireguard outbounds have no transport, but
		// sockopt and finalmask still apply (Patt behaviour).
		proxy.StreamSettings = &streamSettings{}
		applySockoptFinalMask(proxy.StreamSettings, p)
	}
	if opts.Mux && p.Protocol != ProtocolWireGuard {
		proxy.Mux = &muxConfig{
			Enabled:         true,
			Concurrency:     opts.MuxConcurrency,
			XudpConcurrency: opts.MuxXudpConcurrency,
			XudpProxyUDP443: opts.MuxXudpProxyUDP443,
		}
	}
	applyGlobalFragment(&proxy, p, opts)
	if p.Transport == "xdrive" {
		// xdrive requires Mux.Cool (PattNG behaviour).
		proxy.Mux = &muxConfig{
			Enabled:         true,
			Concurrency:     8,
			XudpConcurrency: 16,
			XudpProxyUDP443: "reject",
		}
	}
	outbounds := []outbound{proxy}
	if tag == "proxy" {
		outbounds = append(outbounds,
			outbound{Tag: "direct", Protocol: "freedom"},
			outbound{Tag: "block", Protocol: "blackhole"})
	}
	// The ECH outbound is appended after the others and dialed
	// through tlsSettings.echSockopt.dialerProxy. An invalid
	// object or a tag colliding with proxy/direct/block is
	// dropped rather than breaking the whole config.
	if p.Security == SecurityTLS && strings.TrimSpace(p.EchOutbound) != "" &&
		proxy.StreamSettings != nil && proxy.StreamSettings.TLSSettings != nil {
		raw, err := parseSafeOutbound(p.EchOutbound, true)
		if err == nil {
			tag, _ := raw["tag"].(string)
			proto, _ := raw["protocol"].(string)
			if tag != "" && proto != "" && tag != "direct" && tag != "block" &&
				!strings.HasPrefix(tag, "proxy") {
				proxy.StreamSettings.TLSSettings.EchSockopt =
					&sockoptSettings{DialerProxy: tag}
				flattenLegacyOutbound(raw)
				outbounds = append(outbounds, outbound{
					Tag: tag, Protocol: proto, Settings: raw["settings"], raw: raw,
				})
			}
		}
	}
	return outbounds
}

// applyGlobalFragment adds the global finalmask tcp fragment to a
// proxy outbound. The profile's own finalMask wins, and protocols
// without a TCP dial (WireGuard, mKCP, xdrive) are skipped.
func applyGlobalFragment(proxy *outbound, p *Profile, opts ConfigOptions) {
	if !opts.Fragment || p.Protocol == ProtocolWireGuard ||
		p.Transport == "kcp" || p.Transport == "xdrive" ||
		strings.Contains(strings.ToLower(p.DialMode), "decoy222") {
		// Decoy222 must see one unsplit ClientHello; the global
		// fragment finalmask would chop it before the decoy.
		return
	}
	if strings.TrimSpace(p.FinalMask) != "" && json.Valid([]byte(p.FinalMask)) {
		return
	}
	if proxy.StreamSettings == nil {
		proxy.StreamSettings = &streamSettings{Network: "tcp"}
	}
	mask := map[string]any{}
	if len(proxy.StreamSettings.Finalmask) > 0 {
		if json.Unmarshal(proxy.StreamSettings.Finalmask, &mask) != nil {
			return
		}
		if _, exists := mask["tcp"]; exists {
			return
		}
	}
	mask["tcp"] = []any{map[string]any{
		"type": "fragment",
		"settings": map[string]any{
			"packets":  opts.FragmentPackets,
			"lengths":  []string{opts.FragmentLength},
			"delays":   []string{opts.FragmentInterval},
			"maxSplit": strconv.Itoa(opts.FragmentMaxSplit),
		},
	}}
	raw, err := json.Marshal(mask)
	if err == nil {
		proxy.StreamSettings.Finalmask = raw
	}
}

// setDialerProxy makes an outbound connect through another
// outbound tag (proxy chain). Custom JSON outbounds keep their raw
// shape with streamSettings.sockopt.dialerProxy merged in.
func setDialerProxy(o *outbound, tag string) {
	if o.raw != nil {
		ss, _ := o.raw["streamSettings"].(map[string]any)
		if ss == nil {
			ss = map[string]any{}
			o.raw["streamSettings"] = ss
		}
		sockopt, _ := ss["sockopt"].(map[string]any)
		if sockopt == nil {
			sockopt = map[string]any{}
			ss["sockopt"] = sockopt
		}
		sockopt["dialerProxy"] = tag
		return
	}
	if o.StreamSettings == nil {
		o.StreamSettings = &streamSettings{}
	}
	if o.StreamSettings.Network == "" {
		// Socks/http/wireguard hops carry no transport, but the
		// core rejects an empty network once dialerProxy is set.
		o.StreamSettings.Network = "tcp"
	}
	if o.StreamSettings.Sockopt == nil {
		o.StreamSettings.Sockopt = &sockoptSettings{}
	}
	o.StreamSettings.Sockopt.DialerProxy = tag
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
		flow := p.Flow
		if p.Transport == "xdrive" {
			// Xray rejects a VLESS flow on xdrive; the stored
			// value is kept in the link, unused here.
			flow = ""
		}
		return map[string]any{
			"address":    p.Address,
			"port":       p.Port,
			"id":         p.UUID,
			"encryption": encryption,
			"flow":       flow,
		}
	case ProtocolVMess:
		cipher := p.SecurityCipher
		if cipher == "" {
			cipher = "auto"
		}
		return map[string]any{
			"address":  p.Address,
			"port":     p.Port,
			"id":       p.UUID,
			"security": cipher,
		}
	case ProtocolTrojan:
		return map[string]any{
			"address":  p.Address,
			"port":     p.Port,
			"password": p.Password,
		}
	case ProtocolShadowsocks:
		return map[string]any{
			"address":  p.Address,
			"port":     p.Port,
			"method":   p.Method,
			"password": p.Password,
		}
	case ProtocolWireGuard:
		addresses := splitList(p.WgInterfaceAddress)
		if len(addresses) == 0 {
			addresses = []string{"172.16.0.2/32"}
		}
		peer := map[string]any{
			"publicKey": p.PublicKey,
			"endpoint":  net.JoinHostPort(p.Address, strconv.Itoa(p.Port)),
		}
		if p.WgPresharedKey != "" {
			peer["preSharedKey"] = p.WgPresharedKey
		}
		mtu := p.WgMtu
		if mtu <= 0 {
			mtu = 1280
		}
		settings := map[string]any{
			"secretKey": p.Password,
			"address":   addresses,
			"peers":     []any{peer},
			"mtu":       mtu,
		}
		if reserved, err := parseReserved(p.WgReserved); err == nil && len(reserved) > 0 {
			settings["reserved"] = reserved
		}
		if dns := splitList(p.WgDns); len(dns) > 0 {
			settings["remoteDNS"] = dns
		}
		return settings
	case ProtocolSocks, ProtocolHTTP:
		settings := map[string]any{"address": p.Address, "port": p.Port}
		if p.Username != "" || p.Password != "" {
			settings["user"] = p.Username
			settings["pass"] = p.Password
		}
		return settings
	}
	return nil
}

// flattenLegacyOutbound migrates a user-supplied custom/ECH outbound
// from the removed nested vnext/servers settings shape to the flat
// shape required by the pinned Xray core. Unknown protocols and
// already-flat settings are left untouched.
func flattenLegacyOutbound(raw map[string]any) {
	protocol, _ := raw["protocol"].(string)
	settings, _ := raw["settings"].(map[string]any)
	if settings == nil {
		return
	}
	key := ""
	switch strings.ToLower(protocol) {
	case "vless", "vmess":
		key = "vnext"
	case "trojan", "shadowsocks", "socks", "http":
		key = "servers"
	default:
		return
	}
	list, _ := settings[key].([]any)
	if len(list) == 0 {
		return
	}
	first, _ := list[0].(map[string]any)
	if first == nil {
		return
	}
	delete(settings, key)
	for name, value := range first {
		if name == "users" {
			continue
		}
		if _, exists := settings[name]; !exists {
			settings[name] = value
		}
	}
	users, _ := first["users"].([]any)
	if len(users) == 0 {
		return
	}
	user, _ := users[0].(map[string]any)
	for name, value := range user {
		if name == "alterId" {
			continue
		}
		if _, exists := settings[name]; !exists {
			settings[name] = value
		}
	}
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
	XdriveSettings      any              `json:"xdriveSettings,omitempty"`
	Sockopt             *sockoptSettings `json:"sockopt,omitempty"`
	Finalmask           json.RawMessage  `json:"finalmask,omitempty"`
}

type sockoptSettings struct {
	DialMode       string `json:"dialMode,omitempty"`
	TCPUserTimeout int    `json:"tcpUserTimeout,omitempty"`
	DialerProxy    string `json:"dialerProxy,omitempty"`
}

// tcpUserTimeoutApplies reports whether tcpUserTimeout counts for
// the profile: only where the outbound connects over TCP (PattNG's
// rule). SOCKS/HTTP always; the stream protocols unless mKCP, or
// XHTTP/xdrive with TLS and ALPN h3 alone, which dials QUIC. A
// value that does not count is kept in the link, unused here.
func tcpUserTimeoutApplies(p *Profile) bool {
	switch p.Protocol {
	case ProtocolSocks, ProtocolHTTP:
		return true
	case ProtocolVMess, ProtocolVLESS, ProtocolShadowsocks, ProtocolTrojan:
		switch p.Transport {
		case "kcp":
			return false
		case "xhttp", "xdrive":
			return !(p.Security == SecurityTLS &&
				len(p.ALPN) == 1 && strings.EqualFold(p.ALPN[0], "h3"))
		}
		return true
	}
	return false
}

func applySockoptFinalMask(ss *streamSettings, p *Profile) {
	timeout := 0
	if tcpUserTimeoutApplies(p) {
		timeout = p.TCPUserTimeout
	}
	if p.DialMode != "" || timeout > 0 {
		ss.Sockopt = &sockoptSettings{DialMode: p.DialMode, TCPUserTimeout: timeout}
	}
	if strings.TrimSpace(p.FinalMask) != "" && json.Valid([]byte(p.FinalMask)) {
		ss.Finalmask = json.RawMessage(p.FinalMask)
	}
}

type tlsSettings struct {
	ServerName              string           `json:"serverName,omitempty"`
	ALPN                    []string         `json:"alpn,omitempty"`
	Fingerprint             string           `json:"fingerprint,omitempty"`
	AllowInsecure           bool             `json:"allowInsecure,omitempty"`
	CipherSuites            string           `json:"cipherSuites,omitempty"`
	EchConfigList           string           `json:"echConfigList,omitempty"`
	EchSockopt              *sockoptSettings `json:"echSockopt,omitempty"`
	CurvePreferences        []string         `json:"curvePreferences,omitempty"`
	EnableSessionResumption bool             `json:"enableSessionResumption,omitempty"`
	VerifyPeerCertByName    string           `json:"verifyPeerCertByName,omitempty"`
	PinnedPeerCertSha256    string           `json:"pinnedPeerCertSha256,omitempty"`
}

type realitySettings struct {
	ServerName    string `json:"serverName,omitempty"`
	Fingerprint   string `json:"fingerprint,omitempty"`
	PublicKey     string `json:"publicKey"`
	ShortID       string `json:"shortId,omitempty"`
	SpiderX       string `json:"spiderX,omitempty"`
	Mldsa65Verify string `json:"mldsa65Verify,omitempty"`
	CipherSuites  string `json:"cipherSuites,omitempty"`
}

func buildStreamSettings(p *Profile) *streamSettings {
	network := p.Transport
	if network == "" {
		network = "tcp"
	}
	if network == "http" {
		network = "h2"
	}
	ss := &streamSettings{Network: network}

	security := p.Security
	if security == "" {
		if p.Protocol == ProtocolTrojan {
			security = SecurityTLS
		} else {
			security = SecurityNone
		}
	}
	ss.Security = string(security)
	fingerprint := p.Fingerprint
	if p.UnsafeFingerprint {
		// patterniha core convention; wired fully in package 6.
		fingerprint = "unsafe"
	}
	switch security {
	case SecurityTLS:
		ss.TLSSettings = &tlsSettings{
			ServerName:              p.SNI,
			ALPN:                    p.ALPN,
			Fingerprint:             fingerprint,
			AllowInsecure:           p.AllowInsecure && p.PinnedCA256 == "",
			CipherSuites:            p.CipherSuites,
			EchConfigList:           p.EchConfigList,
			CurvePreferences:        splitList(p.CurvePreferences),
			EnableSessionResumption: p.SessionResumption,
			VerifyPeerCertByName:    p.VerifyPeerCertByName,
			PinnedPeerCertSha256:    p.PinnedCA256,
		}
	case SecurityReality:
		ss.RealitySettings = &realitySettings{
			ServerName:    p.SNI,
			Fingerprint:   fingerprint,
			PublicKey:     p.PublicKey,
			ShortID:       p.ShortID,
			SpiderX:       p.SpiderX,
			Mldsa65Verify: p.Mldsa65Verify,
			CipherSuites:  p.CipherSuites,
		}
	}

	switch network {
	case "tcp":
		if p.HeaderType == "http" {
			hosts := splitList(p.Host)
			if len(hosts) == 0 {
				hosts = []string{p.Address}
			}
			paths := splitList(p.Path)
			if len(paths) == 0 {
				paths = []string{"/"}
			}
			ss.TCPSettings = map[string]any{"header": map[string]any{
				"type": "http",
				"request": map[string]any{
					"path":    paths,
					"headers": map[string]any{"Host": hosts},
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
		grpc := map[string]any{
			"serviceName":          firstNonEmpty(p.ServiceName, p.Path),
			"authority":            firstNonEmpty(p.Authority, p.Host),
			"idle_timeout":         60,
			"health_check_timeout": 20,
		}
		if p.Mode == "multi" {
			grpc["multiMode"] = true
		}
		ss.GRPCSettings = grpc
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
		if mode := firstNonEmpty(p.XhttpMode, p.Mode); mode != "" {
			xh["mode"] = mode
		}
		if strings.TrimSpace(p.XhttpExtra) != "" {
			var extra map[string]any
			if json.Unmarshal([]byte(p.XhttpExtra), &extra) == nil {
				xh["extra"] = extra
			}
		}
		if p.BrowserDialer != "" {
			xh["browserDialer"] = p.BrowserDialer
		}
		ss.XHTTPSettings = xh
	case "kcp":
		kcp := map[string]any{}
		if p.KcpMtu > 0 {
			kcp["mtu"] = p.KcpMtu
		}
		if p.KcpTti > 0 {
			kcp["tti"] = p.KcpTti
		}
		ss.KCPSettings = kcp
		// Seed and header travel as finalmask mkcp-legacy masks;
		// a valid user finalMask replaces them below.
		masks := []any{}
		if p.Seed == "" {
			masks = append(masks, map[string]any{"type": "mkcp-legacy"})
		} else {
			masks = append(masks, map[string]any{
				"type":     "mkcp-legacy",
				"settings": map[string]any{"value": p.Seed},
			})
		}
		if p.HeaderType != "" && p.HeaderType != "none" {
			header := p.HeaderType
			if header == "wechat-video" {
				header = "wechat"
			}
			settings := map[string]any{"header": header}
			if header == "dns" && p.Host != "" {
				settings["value"] = p.Host
			}
			masks = append(masks, map[string]any{
				"type": "mkcp-legacy", "settings": settings,
			})
		}
		if raw, err := json.Marshal(map[string]any{"udp": masks}); err == nil {
			ss.Finalmask = raw
		}
	case "h2":
		h := map[string]any{"path": pathOrRoot(p.Path)}
		if hosts := splitList(p.Host); len(hosts) > 0 {
			h["host"] = hosts
		}
		ss.HTTPSettings = h
	case "xdrive":
		settings := map[string]any{}
		if strings.TrimSpace(p.XdriveExtra) != "" {
			var extra map[string]any
			if json.Unmarshal([]byte(p.XdriveExtra), &extra) == nil {
				settings = extra
			}
		}
		service := strings.TrimSpace(p.XdriveService)
		if service == "" || strings.EqualFold(service, "Google Drive") {
			service = "google-drive"
		}
		settings["service"] = service
		if p.Path != "" {
			settings["remoteFolder"] = p.Path
		}
		if secrets := splitList(p.XdriveSecrets); len(secrets) > 0 {
			settings["secrets"] = secrets
		}
		ss.XdriveSettings = settings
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
	Balancers      []balancer    `json:"balancers,omitempty"`
}

type balancer struct {
	Tag      string           `json:"tag"`
	Selector []string         `json:"selector"`
	Strategy balancerStrategy `json:"strategy"`
}

type balancerStrategy struct {
	Type     string         `json:"type"`
	Settings map[string]any `json:"settings,omitempty"`
}

type routingRule struct {
	Type        string   `json:"type"`
	OutboundTag string   `json:"outboundTag,omitempty"`
	BalancerTag string   `json:"balancerTag,omitempty"`
	InboundTag  []string `json:"inboundTag,omitempty"`
	IP          []string `json:"ip,omitempty"`
	Domain      []string `json:"domain,omitempty"`
	Port        string   `json:"port,omitempty"`
	Network     string   `json:"network,omitempty"`
	Protocol    []string `json:"protocol,omitempty"`
	Process     []string `json:"process,omitempty"`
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

func buildRouting(mode RoutingMode, rules []RoutingRule, group bool, strategy, domainStrategy string) *routingConfig {
	if domainStrategy == "" {
		domainStrategy = "AsIs"
	}
	r := &routingConfig{DomainStrategy: domainStrategy, Rules: []routingRule{}}
	// User rules first, in order; the preset mode's rules follow.
	for _, rule := range rules {
		if !rule.IsEnabled() {
			continue
		}
		if len(rule.IP) > 0 {
			// Resolve names so IP rules can match them too.
			if r.DomainStrategy == "AsIs" {
				r.DomainStrategy = "IPIfNonMatch"
			}
		}
		built := rule.toConfigRule()
		if group && built.OutboundTag == "proxy" {
			built.OutboundTag = ""
			built.BalancerTag = "policy"
		}
		r.Rules = append(r.Rules, built)
	}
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
	if group {
		if strategy == "" {
			strategy = "leastPing"
		}
		b := balancer{Tag: "policy", Selector: []string{"proxy-"},
			Strategy: balancerStrategy{Type: strategy}}
		if strategy == "leastLoad" {
			b.Strategy.Settings = map[string]any{
				"expected": 1, "baselines": []string{"1s"}, "tolerance": 0.01,
			}
		}
		r.Balancers = []balancer{b}
		// Everything not matched above goes through the balancer
		// instead of falling through to the first outbound.
		r.Rules = append(r.Rules, routingRule{
			Type: "field", BalancerTag: "policy",
			InboundTag: []string{"socks-in", "http-in"},
		})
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
