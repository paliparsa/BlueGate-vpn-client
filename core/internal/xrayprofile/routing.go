package xrayprofile

import (
	"fmt"
	"net"
	"regexp"
	"strconv"
	"strings"
)

// RoutingRule is one user-defined Xray routing rule (package 2 of
// the Patt-feature sequence). Rules are tried in order, before the
// preset mode's rules; the first match decides the outbound.
// Outbound is "proxy", "direct", or "block". At least one matcher
// (domain, ip, port, network, protocol, process) must be set.
// Domain entries follow Xray syntax: "domain:example.com" (suffix),
// "full:host", "keyword:text", "regexp:...", or a bare suffix.
// geoip:/geosite: entries are rejected: the embedded core ships
// without geo data files, so they would silently never match.
type RoutingRule struct {
	Name     string   `json:"name,omitempty"`
	Enabled  *bool    `json:"enabled,omitempty"`
	Outbound string   `json:"outbound"`
	Domain   []string `json:"domain,omitempty"`
	IP       []string `json:"ip,omitempty"`
	Port     string   `json:"port,omitempty"`
	Network  string   `json:"network,omitempty"`
	Protocol []string `json:"protocol,omitempty"`
	Process  []string `json:"process,omitempty"`
}

// IsEnabled reports whether the rule applies (unset means on).
func (r RoutingRule) IsEnabled() bool { return r.Enabled == nil || *r.Enabled }

var routingProtocols = map[string]bool{
	"http": true, "tls": true, "bittorrent": true, "quic": true,
}

// ValidateRoutingRules checks user rules the way the config builder
// needs them, with errors naming the offending rule.
func ValidateRoutingRules(rules []RoutingRule) error {
	if len(rules) > 200 {
		return fmt.Errorf("routing rules: at most 200 rules")
	}
	for i, r := range rules {
		if err := r.validate(); err != nil {
			name := strings.TrimSpace(r.Name)
			if name == "" {
				name = strconv.Itoa(i + 1)
			}
			return fmt.Errorf("routing rule %q: %w", name, err)
		}
	}
	return nil
}

func (r RoutingRule) validate() error {
	switch strings.TrimSpace(r.Outbound) {
	case "proxy", "direct", "block":
	default:
		return fmt.Errorf("outbound %q must be proxy, direct, or block", r.Outbound)
	}
	if len(r.Domain)+len(r.IP)+len(r.Protocol)+len(r.Process) == 0 &&
		strings.TrimSpace(r.Port) == "" && strings.TrimSpace(r.Network) == "" {
		return fmt.Errorf("set at least one matcher (domain, ip, port, network, protocol, or process)")
	}
	for _, d := range r.Domain {
		if err := validateDomainEntry(d); err != nil {
			return err
		}
	}
	for _, ip := range r.IP {
		if err := validateIPEntry(ip); err != nil {
			return err
		}
	}
	if err := validatePortSpec(r.Port); err != nil {
		return err
	}
	switch strings.ReplaceAll(strings.ToLower(strings.TrimSpace(r.Network)), " ", "") {
	case "", "tcp", "udp", "tcp,udp", "udp,tcp":
	default:
		return fmt.Errorf("network %q must be tcp, udp, or tcp,udp", r.Network)
	}
	for _, p := range r.Protocol {
		if !routingProtocols[strings.ToLower(strings.TrimSpace(p))] {
			return fmt.Errorf("protocol %q must be http, tls, bittorrent, or quic", p)
		}
	}
	for _, p := range r.Process {
		if strings.TrimSpace(p) == "" || len(p) > 512 || strings.ContainsRune(p, 0) {
			return fmt.Errorf("process %q is not usable", p)
		}
	}
	return nil
}

func validateDomainEntry(d string) error {
	d = strings.TrimSpace(d)
	if d == "" || len(d) > 512 || strings.ContainsAny(d, " \t\r\n") {
		return fmt.Errorf("domain %q is not usable", d)
	}
	lower := strings.ToLower(d)
	if strings.HasPrefix(lower, "geosite:") || strings.HasPrefix(lower, "geoip:") {
		return fmt.Errorf("domain %q needs geo data files this app does not bundle; use domain:, full:, keyword:, or regexp:", d)
	}
	for _, prefix := range []string{"domain:", "full:", "keyword:"} {
		if strings.HasPrefix(lower, prefix) {
			if len(d) == len(prefix) {
				return fmt.Errorf("domain %q is empty after %s", d, prefix)
			}
			return nil
		}
	}
	if strings.HasPrefix(lower, "regexp:") {
		if _, err := regexp.Compile(d[len("regexp:"):]); err != nil {
			return fmt.Errorf("domain %q is not a valid regexp", d)
		}
		return nil
	}
	if strings.Contains(d, ":") {
		return fmt.Errorf("domain %q has an unknown prefix; use domain:, full:, keyword:, or regexp:", d)
	}
	return nil
}

func validateIPEntry(ip string) error {
	ip = strings.TrimSpace(ip)
	if strings.HasPrefix(strings.ToLower(ip), "geoip:") {
		return fmt.Errorf("ip %q needs geo data files this app does not bundle; use an IP or CIDR range", ip)
	}
	if net.ParseIP(ip) != nil {
		return nil
	}
	if _, _, err := net.ParseCIDR(ip); err == nil {
		return nil
	}
	return fmt.Errorf("ip %q is not an IP address or CIDR range", ip)
}

// validatePortSpec accepts Xray's port syntax: "443", "80,443",
// "1000-2000", or a mix.
func validatePortSpec(spec string) error {
	spec = strings.TrimSpace(spec)
	if spec == "" {
		return nil
	}
	for _, part := range strings.Split(spec, ",") {
		part = strings.TrimSpace(part)
		lo, hi, isRange := strings.Cut(part, "-")
		start, err := strconv.Atoi(strings.TrimSpace(lo))
		if err != nil || start < 1 || start > 65535 {
			return fmt.Errorf("port %q is not usable", spec)
		}
		if isRange {
			end, err := strconv.Atoi(strings.TrimSpace(hi))
			if err != nil || end < start || end > 65535 {
				return fmt.Errorf("port %q is not usable", spec)
			}
		}
	}
	return nil
}

func trimmedList(values []string, lower bool) []string {
	if len(values) == 0 {
		return nil
	}
	out := make([]string, 0, len(values))
	for _, value := range values {
		value = strings.TrimSpace(value)
		if lower {
			value = strings.ToLower(value)
		}
		if value != "" {
			out = append(out, value)
		}
	}
	return out
}

// toConfigRule renders the rule as an Xray field rule. Every matcher
// is trimmed the same way validation trims it, so a rule written
// with spaces still matches instead of silently never firing.
func (r RoutingRule) toConfigRule() routingRule {
	return routingRule{
		Type:        "field",
		OutboundTag: strings.TrimSpace(r.Outbound),
		Domain:      trimmedList(r.Domain, false),
		IP:          trimmedList(r.IP, false),
		Port:        strings.ReplaceAll(strings.TrimSpace(r.Port), " ", ""),
		Network:     strings.ReplaceAll(strings.ToLower(strings.TrimSpace(r.Network)), " ", ""),
		Protocol:    trimmedList(r.Protocol, true),
		Process:     trimmedList(r.Process, false),
	}
}
