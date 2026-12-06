package xrayprofile

import (
	"encoding/base64"
	"encoding/json"
	"fmt"
	"net"
	"net/url"
	"strconv"
	"strings"
)

// ParseLink parses one share link (vless://, vmess://, trojan://, ss://).
func ParseLink(link string) (*Profile, error) {
	raw := strings.TrimSpace(link)
	if raw == "" {
		return nil, fmt.Errorf("xrayprofile: empty link")
	}
	scheme, _, ok := strings.Cut(raw, "://")
	if !ok {
		return nil, fmt.Errorf("xrayprofile: not a share link: %q", truncate(raw))
	}
	var (
		p   *Profile
		err error
	)
	switch strings.ToLower(scheme) {
	case "vless":
		p, err = parseURLLink(raw, ProtocolVLESS)
	case "trojan":
		p, err = parseURLLink(raw, ProtocolTrojan)
	case "vmess":
		p, err = parseVMess(raw)
	case "ss":
		p, err = parseShadowsocks(raw)
	default:
		return nil, fmt.Errorf("xrayprofile: unsupported link scheme %q", scheme)
	}
	if err != nil {
		return nil, err
	}
	p.RawLink = raw
	p.defaults()
	if err := p.Validate(); err != nil {
		return nil, err
	}
	return p, nil
}

func truncate(s string) string {
	if len(s) > 48 {
		return s[:48] + "…"
	}
	return s
}

// parseURLLink handles vless:// and trojan:// URL-form links.
func parseURLLink(raw string, proto Protocol) (*Profile, error) {
	u, err := url.Parse(raw)
	if err != nil {
		return nil, fmt.Errorf("xrayprofile: parse %s link: %w", proto, err)
	}
	p := &Profile{Protocol: proto, Name: u.Fragment}
	if u.User != nil {
		cred := u.User.Username()
		if proto == ProtocolVLESS {
			p.UUID = cred
		} else {
			p.Password = cred
		}
	}
	host, port, err := splitHostPort(u.Host)
	if err != nil {
		return nil, err
	}
	p.Address, p.Port = host, port
	applyQuery(p, u.Query())
	return p, nil
}

func splitHostPort(hostport string) (string, int, error) {
	host, portStr, err := net.SplitHostPort(hostport)
	if err != nil {
		return "", 0, fmt.Errorf("xrayprofile: invalid host:port %q: %w", hostport, err)
	}
	port, err := strconv.Atoi(portStr)
	if err != nil {
		return "", 0, fmt.Errorf("xrayprofile: invalid port %q", portStr)
	}
	if host == "" {
		return "", 0, fmt.Errorf("xrayprofile: missing host in %q", hostport)
	}
	return host, port, nil
}

// applyQuery maps share-link query parameters onto the profile. Unknown
// parameters are preserved in Extra.
func applyQuery(p *Profile, q url.Values) {
	for key, vals := range q {
		if len(vals) == 0 {
			continue
		}
		v := vals[0]
		switch strings.ToLower(key) {
		case "type":
			p.Transport = normalizeTransport(v)
		case "security":
			p.Security = Security(strings.ToLower(v))
		case "sni", "peer":
			p.SNI = v
		case "host":
			p.Host = v
		case "path":
			p.Path = v
		case "servicename":
			p.ServiceName = v
		case "mode":
			p.Mode = v
		case "flow":
			p.Flow = v
		case "encryption":
			p.Encryption = v
		case "fp", "fingerprint":
			if strings.EqualFold(v, "unsafe") {
				p.UnsafeFingerprint = true
			} else {
				p.Fingerprint = v
			}
		case "alpn":
			p.ALPN = splitList(v)
		case "pbk", "publickey":
			p.PublicKey = v
		case "sid", "shortid":
			p.ShortID = v
		case "spx", "spiderx":
			p.SpiderX = v
		case "headertype":
			p.HeaderType = v
		case "seed", "key":
			// mKCP seed travels as seed= (v2rayNG) or key= (some panels).
			if p.Seed == "" {
				p.Seed = v
			}
		case "ciphersuites", "cipher-suites", "cs":
			p.CipherSuites = v
		case "allowinsecure", "insecure":
			p.AllowInsecure = truthy(v)
		case "unsafefingerprint", "unsafe-fingerprint":
			p.UnsafeFingerprint = truthy(v)
		case "plugin":
			p.Plugin = v
		default:
			if p.Extra == nil {
				p.Extra = map[string]string{}
			}
			p.Extra[key] = v
		}
	}
}

func normalizeTransport(v string) string {
	switch strings.ToLower(strings.TrimSpace(v)) {
	case "", "tcp", "raw":
		return "tcp"
	case "ws", "websocket":
		return "ws"
	case "grpc", "gun":
		return "grpc"
	case "h2", "http":
		return "http"
	case "httpupgrade":
		return "httpupgrade"
	case "xhttp", "splithttp":
		return "xhttp"
	case "kcp", "mkcp":
		return "kcp"
	case "quic":
		return "quic"
	default:
		return strings.ToLower(v)
	}
}

func splitList(v string) []string {
	var out []string
	for _, part := range strings.Split(v, ",") {
		if part = strings.TrimSpace(part); part != "" {
			out = append(out, part)
		}
	}
	return out
}

func truthy(v string) bool {
	switch strings.ToLower(strings.TrimSpace(v)) {
	case "1", "true", "yes":
		return true
	}
	return false
}

// decodeBase64Loose decodes standard or URL-safe base64 with or without
// padding, ignoring whitespace.
func decodeBase64Loose(s string) ([]byte, error) {
	s = strings.Map(func(r rune) rune {
		if r == ' ' || r == '\n' || r == '\r' || r == '\t' {
			return -1
		}
		return r
	}, s)
	if pad := len(s) % 4; pad != 0 {
		s += strings.Repeat("=", 4-pad)
	}
	for _, enc := range []*base64.Encoding{base64.StdEncoding, base64.URLEncoding} {
		if b, err := enc.DecodeString(s); err == nil {
			return b, nil
		}
	}
	return nil, fmt.Errorf("xrayprofile: invalid base64")
}

// vmessJSON is the classic vmess:// base64 JSON payload.
type vmessJSON struct {
	V    any    `json:"v"`
	PS   string `json:"ps"`
	Add  string `json:"add"`
	Port any    `json:"port"`
	ID   string `json:"id"`
	Aid  any    `json:"aid"`
	Scy  string `json:"scy"`
	Net  string `json:"net"`
	Type string `json:"type"`
	Host string `json:"host"`
	Path string `json:"path"`
	TLS  string `json:"tls"`
	SNI  string `json:"sni"`
	ALPN string `json:"alpn"`
	FP   string `json:"fp"`
}

func parseVMess(raw string) (*Profile, error) {
	body := strings.TrimPrefix(raw, "vmess://")
	// Some panels append a fragment remark after the base64 payload.
	remark := ""
	if i := strings.Index(body, "#"); i >= 0 {
		remark, _ = url.PathUnescape(body[i+1:])
		body = body[:i]
	}
	decoded, err := decodeBase64Loose(body)
	if err != nil {
		return nil, fmt.Errorf("xrayprofile: vmess payload: %w", err)
	}
	var v vmessJSON
	if err := json.Unmarshal(decoded, &v); err != nil {
		return nil, fmt.Errorf("xrayprofile: vmess JSON: %w", err)
	}
	port, err := anyInt(v.Port)
	if err != nil {
		return nil, fmt.Errorf("xrayprofile: vmess port: %w", err)
	}
	aid, _ := anyInt(v.Aid)
	p := &Profile{
		Protocol:       ProtocolVMess,
		Name:           v.PS,
		Address:        v.Add,
		Port:           port,
		UUID:           v.ID,
		AlterID:        aid,
		SecurityCipher: v.Scy,
		Transport:      normalizeTransport(v.Net),
		HeaderType:     v.Type,
		Host:           v.Host,
		Path:           v.Path,
		SNI:            v.SNI,
		Fingerprint:    v.FP,
	}
	if remark != "" && p.Name == "" {
		p.Name = remark
	}
	if v.ALPN != "" {
		p.ALPN = splitList(v.ALPN)
	}
	switch strings.ToLower(v.TLS) {
	case "tls":
		p.Security = SecurityTLS
	case "reality":
		p.Security = SecurityReality
	default:
		p.Security = SecurityNone
	}
	if p.Transport == "grpc" && p.ServiceName == "" {
		// vmess JSON carries the gRPC service name in path.
		p.ServiceName = p.Path
	}
	return p, nil
}

func anyInt(v any) (int, error) {
	switch n := v.(type) {
	case float64:
		return int(n), nil
	case string:
		if n == "" {
			return 0, nil
		}
		return strconv.Atoi(n)
	case nil:
		return 0, nil
	default:
		return 0, fmt.Errorf("not a number: %v", v)
	}
}

// parseShadowsocks handles SIP002 and legacy ss:// links.
func parseShadowsocks(raw string) (*Profile, error) {
	rest := strings.TrimPrefix(raw, "ss://")
	remark := ""
	if i := strings.Index(rest, "#"); i >= 0 {
		remark, _ = url.PathUnescape(rest[i+1:])
		rest = rest[:i]
	}
	p := &Profile{Protocol: ProtocolShadowsocks, Name: remark, Transport: "tcp"}

	if at := strings.LastIndex(rest, "@"); at >= 0 {
		// SIP002: ss://userinfo@host:port/?plugin=...
		userinfo, hostpart := rest[:at], rest[at+1:]
		if i := strings.Index(hostpart, "?"); i >= 0 {
			q, _ := url.ParseQuery(strings.TrimPrefix(hostpart[i:], "?"))
			applyQuery(p, q)
			hostpart = hostpart[:i]
		}
		hostpart = strings.TrimSuffix(hostpart, "/")
		host, port, err := splitHostPort(hostpart)
		if err != nil {
			return nil, err
		}
		p.Address, p.Port = host, port
		method, password, err := decodeSSUserinfo(userinfo)
		if err != nil {
			return nil, err
		}
		p.Method, p.Password = method, password
		return p, nil
	}

	// Legacy: ss://base64(method:password@host:port)
	decoded, err := decodeBase64Loose(rest)
	if err != nil {
		return nil, fmt.Errorf("xrayprofile: ss payload: %w", err)
	}
	s := string(decoded)
	at := strings.LastIndex(s, "@")
	if at < 0 {
		return nil, fmt.Errorf("xrayprofile: ss legacy payload missing @")
	}
	cred, hostpart := s[:at], s[at+1:]
	method, password, ok := strings.Cut(cred, ":")
	if !ok {
		return nil, fmt.Errorf("xrayprofile: ss legacy payload missing method:password")
	}
	host, port, err := splitHostPort(hostpart)
	if err != nil {
		return nil, err
	}
	p.Address, p.Port, p.Method, p.Password = host, port, method, password
	return p, nil
}

func decodeSSUserinfo(userinfo string) (string, string, error) {
	// Plain form method:password (password may be URL-escaped).
	if strings.Contains(userinfo, ":") {
		method, password, _ := strings.Cut(userinfo, ":")
		if unescaped, err := url.PathUnescape(password); err == nil {
			password = unescaped
		}
		return method, password, nil
	}
	decoded, err := decodeBase64Loose(userinfo)
	if err != nil {
		return "", "", fmt.Errorf("xrayprofile: ss userinfo: %w", err)
	}
	method, password, ok := strings.Cut(string(decoded), ":")
	if !ok {
		return "", "", fmt.Errorf("xrayprofile: ss userinfo missing method:password")
	}
	return method, password, nil
}
