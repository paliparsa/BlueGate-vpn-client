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
		return nil, fmt.Errorf("xrayprofile: not a share link")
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
	case "socks":
		p, err = parseProxyLink(raw, ProtocolSocks)
	case "http":
		p, err = parseProxyLink(raw, ProtocolHTTP)
	case "wireguard":
		p, err = parseURLLink(raw, ProtocolWireGuard)
	case "custom":
		p, err = parseCustomLink(raw)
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

// parseURLLink handles vless:// and trojan:// URL-form links.
func parseURLLink(raw string, proto Protocol) (*Profile, error) {
	u, err := url.Parse(raw)
	if err != nil {
		// url.Parse errors quote the whole link, credentials and
		// all; never let them reach a log or an API answer.
		return nil, fmt.Errorf("xrayprofile: parse %s link failed", proto)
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
		return "", 0, fmt.Errorf("xrayprofile: invalid host:port")
	}
	port, err := strconv.Atoi(portStr)
	if err != nil {
		return "", 0, fmt.Errorf("xrayprofile: invalid port")
	}
	if host == "" {
		return "", 0, fmt.Errorf("xrayprofile: missing host")
	}
	return host, port, nil
}

// applyQuery maps share-link query parameters onto the profile. Unknown
// parameters are preserved in Extra.
func applyQuery(p *Profile, q url.Values) {
	// Transport first: a bare mode= belongs to gRPC or XHTTP by it.
	for key, vals := range q {
		if strings.EqualFold(key, "type") && len(vals) > 0 {
			p.Transport = normalizeTransport(vals[0])
		}
	}
	for key, vals := range q {
		if len(vals) == 0 {
			continue
		}
		v := vals[0]
		switch strings.ToLower(key) {
		case "type":
			// Handled above.
			_ = v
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
		case "authority":
			p.Authority = v
		case "mode":
			_, hasXhttpMode := q["xhttpMode"]
			if p.Transport == "xhttp" && !hasXhttpMode {
				p.XhttpMode = v
			} else {
				p.Mode = v
			}
		case "grpcmode":
			p.Mode = v
		case "xhttpmode":
			p.XhttpMode = v
		case "extra", "xhttpextra":
			p.XhttpExtra = v
		case "xdriveservice":
			p.XdriveService = v
		case "xdrivesecrets":
			p.XdriveSecrets = v
		case "xdriveextra":
			p.XdriveExtra = v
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
		case "pqv", "mldsa65verify":
			p.Mldsa65Verify = v
		case "headertype":
			p.HeaderType = v
		case "mtu", "kcpmtu":
			if p.Protocol == ProtocolWireGuard {
				p.WgMtu, _ = strconv.Atoi(v)
			} else {
				p.KcpMtu, _ = strconv.Atoi(v)
			}
		case "presharedkey":
			p.WgPresharedKey = v
		case "address":
			if p.Protocol == ProtocolWireGuard {
				p.WgInterfaceAddress = v
			} else {
				if p.Extra == nil {
					p.Extra = map[string]string{}
				}
				p.Extra[key] = v
			}
		case "reserved":
			p.WgReserved = v
		case "dns":
			if p.Protocol == ProtocolWireGuard {
				p.WgDns = v
			} else {
				if p.Extra == nil {
					p.Extra = map[string]string{}
				}
				p.Extra[key] = v
			}
		case "tti", "kcptti":
			p.KcpTti, _ = strconv.Atoi(v)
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
		case "ech", "echconfiglist":
			p.EchConfigList = v
		case "echoutbound":
			p.EchOutbound = v
		case "dialmode", "dm":
			p.DialMode = v
		case "tcpusertimeout", "tut":
			p.TCPUserTimeout, _ = strconv.Atoi(v)
		case "targetstrategy", "ts":
			p.TargetStrategy = v
		case "browserdialer", "bd":
			p.BrowserDialer = v
		case "finalmask", "fm":
			p.FinalMask = v
		case "curvepreferences", "cp":
			p.CurvePreferences = v
		case "sessionresumption", "enablesessionresumption", "esr":
			p.SessionResumption = truthy(v)
		case "verifypeercertbyname", "vpcbn", "vcn":
			p.VerifyPeerCertByName = v
		case "pinnedca256", "pinnedpeercertificatechainsha256", "pcs":
			p.PinnedCA256 = v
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
		return "h2"
	case "httpupgrade":
		return "httpupgrade"
	case "xhttp", "splithttp":
		return "xhttp"
	case "kcp", "mkcp":
		return "kcp"
	case "xdrive":
		return "xdrive"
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
	SN   string `json:"serviceName"`
	Auth string `json:"authority"`
	Mode string `json:"mode"`
	XM   string `json:"xhttpMode"`
	Seed string `json:"seed"`
	MTU  any    `json:"kcpMtu"`
	TTI  any    `json:"kcpTti"`
	XE   string `json:"xhttpExtra"`
	XDS  string `json:"xdriveService"`
	XDSe string `json:"xdriveSecrets"`
	XDE  string `json:"xdriveExtra"`
	TLS  string `json:"tls"`
	SNI  string `json:"sni"`
	ALPN string `json:"alpn"`
	FP   string `json:"fp"`
	ECH  string `json:"ech"`
	CS   string `json:"cipherSuites"`
	AI   any    `json:"allowInsecure"`
	EO   string `json:"echOutbound"`
	PBK  string `json:"pbk"`
	SID  string `json:"sid"`
	SPX  string `json:"spx"`
	PQV  string `json:"pqv"`
	DM   string `json:"dialMode"`
	TUT  any    `json:"tcpUserTimeout"`
	TS   string `json:"targetStrategy"`
	BD   string `json:"browserDialer"`
	FM   string `json:"finalMask"`
	CP   string `json:"curvePreferences"`
	ESR  any    `json:"sessionResumption"`
	VPC  string `json:"verifyPeerCertByName"`
	PCS  string `json:"pinnedCA256"`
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
		Protocol:             ProtocolVMess,
		Name:                 v.PS,
		Address:              v.Add,
		Port:                 port,
		UUID:                 v.ID,
		AlterID:              aid,
		SecurityCipher:       v.Scy,
		Transport:            normalizeTransport(v.Net),
		HeaderType:           v.Type,
		Host:                 v.Host,
		Path:                 v.Path,
		ServiceName:          v.SN,
		Authority:            v.Auth,
		Mode:                 v.Mode,
		XhttpMode:            v.XM,
		Seed:                 v.Seed,
		XhttpExtra:           v.XE,
		XdriveService:        v.XDS,
		XdriveSecrets:        v.XDSe,
		XdriveExtra:          v.XDE,
		CipherSuites:         v.CS,
		EchOutbound:          v.EO,
		PublicKey:            v.PBK,
		ShortID:              v.SID,
		SpiderX:              v.SPX,
		Mldsa65Verify:        v.PQV,
		SNI:                  v.SNI,
		Fingerprint:          v.FP,
		EchConfigList:        v.ECH,
		DialMode:             v.DM,
		TargetStrategy:       v.TS,
		BrowserDialer:        v.BD,
		FinalMask:            v.FM,
		CurvePreferences:     v.CP,
		VerifyPeerCertByName: v.VPC,
		PinnedCA256:          v.PCS,
	}
	p.TCPUserTimeout, _ = anyInt(v.TUT)
	p.KcpMtu, _ = anyInt(v.MTU)
	p.KcpTti, _ = anyInt(v.TTI)
	if b, ok := v.AI.(bool); ok {
		p.AllowInsecure = b
	} else if str, ok := v.AI.(string); ok {
		p.AllowInsecure = truthy(str)
	}
	if b, ok := v.ESR.(bool); ok {
		p.SessionResumption = b
	} else if str, ok := v.ESR.(string); ok {
		p.SessionResumption = truthy(str)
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
		// Classic vmess JSON carries the gRPC service name in path
		// and the authority in host.
		p.ServiceName = p.Path
		if p.Authority == "" {
			p.Authority = p.Host
		}
	}
	if p.Transport == "xhttp" && p.XhttpMode == "" {
		p.XhttpMode = p.Mode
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

// parseProxyLink handles socks:// and http:// proxy links with
// optional user:password auth (plain or base64 userinfo).
func parseProxyLink(raw string, proto Protocol) (*Profile, error) {
	u, err := url.Parse(raw)
	if err != nil || u.Host == "" {
		return nil, fmt.Errorf("xrayprofile: parse %s link failed", proto)
	}
	p := &Profile{Protocol: proto, Name: u.Fragment, Transport: "tcp"}
	host, portStr, err := net.SplitHostPort(u.Host)
	if err != nil {
		// No port: the conventional default for the protocol.
		host = u.Hostname()
		portStr = "1080"
		if proto == ProtocolHTTP {
			portStr = "8080"
		}
	}
	port, err := strconv.Atoi(portStr)
	if err != nil || host == "" {
		return nil, fmt.Errorf("xrayprofile: invalid host:port")
	}
	p.Address, p.Port = host, port
	if u.User != nil {
		p.Username = u.User.Username()
		if pw, ok := u.User.Password(); ok {
			p.Password = pw
		} else if p.Username != "" {
			// Base64 user:pass form some clients emit.
			if decoded, err := decodeBase64Loose(p.Username); err == nil {
				if user, pass, ok := strings.Cut(string(decoded), ":"); ok {
					p.Username, p.Password = user, pass
				}
			}
		}
	}
	applyQuery(p, u.Query())
	return p, nil
}

// parseCustomLink handles custom://<base64url outbound JSON>#name.
func parseCustomLink(raw string) (*Profile, error) {
	rest := strings.TrimPrefix(raw, "custom://")
	name := ""
	if i := strings.Index(rest, "#"); i >= 0 {
		name, _ = url.PathUnescape(rest[i+1:])
		rest = rest[:i]
	}
	decoded, err := decodeBase64Loose(rest)
	if err != nil {
		return nil, fmt.Errorf("xrayprofile: custom payload: %w", err)
	}
	outbound, err := parseCustomOutbound(string(decoded))
	if err != nil {
		return nil, err
	}
	p := &Profile{Protocol: ProtocolCustom, Name: name, CustomJSON: string(decoded)}
	p.Address, p.Port = customAddress(outbound)
	return p, nil
}

// parseCustomOutbound validates raw outbound JSON: an object with a
// non-empty protocol. The JSON is otherwise passed through verbatim.
func parseCustomOutbound(raw string) (map[string]any, error) {
	var outbound map[string]any
	if err := json.Unmarshal([]byte(raw), &outbound); err != nil {
		return nil, fmt.Errorf("xrayprofile: custom outbound is not JSON")
	}
	proto, _ := outbound["protocol"].(string)
	if strings.TrimSpace(proto) == "" {
		return nil, fmt.Errorf("xrayprofile: custom outbound missing protocol")
	}
	return outbound, nil
}

func customAddress(outbound map[string]any) (string, int) {
	settings, _ := outbound["settings"].(map[string]any)
	for _, key := range []string{"servers", "vnext"} {
		list, _ := settings[key].([]any)
		if len(list) == 0 {
			continue
		}
		first, _ := list[0].(map[string]any)
		address, _ := first["address"].(string)
		port, _ := first["port"].(float64)
		if address != "" {
			return address, int(port)
		}
	}
	return "", 0
}

// parseReserved reads the WireGuard reserved bytes (comma separated
// values 0-255) from a share link.
func parseReserved(v string) ([]int, error) {
	var out []int
	for _, part := range strings.Split(v, ",") {
		part = strings.TrimSpace(part)
		if part == "" {
			continue
		}
		n, err := strconv.Atoi(part)
		if err != nil || n < 0 || n > 255 {
			return nil, fmt.Errorf("xrayprofile: wireguard invalid reserved value")
		}
		out = append(out, n)
	}
	return out, nil
}
