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

// Link serializes the profile back to a share link. Supported fields
// round-trip through ParseLink; Extra parameters are re-emitted.
func (p *Profile) Link() (string, error) {
	if err := p.Validate(); err != nil {
		return "", err
	}
	switch p.Protocol {
	case ProtocolVLESS:
		return p.urlLink("vless", p.UUID), nil
	case ProtocolTrojan:
		return p.urlLink("trojan", p.Password), nil
	case ProtocolVMess:
		return p.vmessLink()
	case ProtocolShadowsocks:
		return p.ssLink(), nil
	case ProtocolSocks:
		return p.proxyLink("socks"), nil
	case ProtocolHTTP:
		return p.proxyLink("http"), nil
	case ProtocolWireGuard:
		return p.wireguardLink(), nil
	case ProtocolCustom:
		encoded := base64.RawURLEncoding.EncodeToString([]byte(p.CustomJSON))
		link := "custom://" + encoded
		if p.Name != "" {
			link += "#" + url.PathEscape(p.Name)
		}
		return link, nil
	default:
		return "", fmt.Errorf("xrayprofile: unsupported protocol %q", p.Protocol)
	}
}

func (p *Profile) query() url.Values {
	q := url.Values{}
	set := func(key, value string) {
		if value != "" {
			q.Set(key, value)
		}
	}
	if p.Transport != "" && p.Transport != "tcp" {
		q.Set("type", p.Transport)
	}
	if p.Security != "" && p.Security != SecurityNone {
		q.Set("security", string(p.Security))
	} else if p.Protocol == ProtocolTrojan && p.Security == SecurityNone {
		// Absent security means TLS for Trojan; explicit plain
		// must say so or the round-trip would upgrade it.
		q.Set("security", string(SecurityNone))
	}
	set("sni", p.SNI)
	set("host", p.Host)
	set("path", p.Path)
	set("serviceName", p.ServiceName)
	set("authority", p.Authority)
	set("mode", p.Mode)
	set("xhttpMode", p.XhttpMode)
	set("extra", p.XhttpExtra)
	set("xdriveService", p.XdriveService)
	set("xdriveSecrets", p.XdriveSecrets)
	set("xdriveExtra", p.XdriveExtra)
	set("flow", p.Flow)
	if p.Protocol == ProtocolVLESS && p.Encryption != "" && p.Encryption != "none" {
		q.Set("encryption", p.Encryption)
	}
	if p.UnsafeFingerprint {
		q.Set("fp", "unsafe")
	} else {
		set("fp", p.Fingerprint)
	}
	if len(p.ALPN) > 0 {
		q.Set("alpn", strings.Join(p.ALPN, ","))
	}
	set("pbk", p.PublicKey)
	set("sid", p.ShortID)
	set("spx", p.SpiderX)
	set("pqv", p.Mldsa65Verify)
	if p.HeaderType != "" && p.HeaderType != "none" {
		q.Set("headerType", p.HeaderType)
	}
	set("seed", p.Seed)
	if p.KcpMtu > 0 {
		q.Set("mtu", strconv.Itoa(p.KcpMtu))
	}
	if p.KcpTti > 0 {
		q.Set("tti", strconv.Itoa(p.KcpTti))
	}
	set("cipherSuites", p.CipherSuites)
	if p.AllowInsecure {
		q.Set("allowInsecure", "1")
	}
	set("plugin", p.Plugin)
	set("ech", p.EchConfigList)
	set("echOutbound", p.EchOutbound)
	set("dialMode", p.DialMode)
	if p.TCPUserTimeout > 0 {
		q.Set("tcpUserTimeout", strconv.Itoa(p.TCPUserTimeout))
	}
	// AsIs is the default targetStrategy; PattNG stores it as none.
	if !strings.EqualFold(p.TargetStrategy, "AsIs") {
		set("targetStrategy", p.TargetStrategy)
	}
	set("browserDialer", p.BrowserDialer)
	set("finalMask", p.FinalMask)
	set("curvePreferences", p.CurvePreferences)
	if p.SessionResumption {
		q.Set("sessionResumption", "1")
	}
	set("verifyPeerCertByName", p.VerifyPeerCertByName)
	set("pinnedCA256", p.PinnedCA256)
	for k, v := range p.Extra {
		if q.Get(k) == "" {
			q.Set(k, v)
		}
	}
	return q
}

func (p *Profile) urlLink(scheme, credential string) string {
	u := &url.URL{
		Scheme:   scheme,
		User:     url.User(credential),
		Host:     net.JoinHostPort(p.Address, strconv.Itoa(p.Port)),
		RawQuery: p.query().Encode(),
		Fragment: p.Name,
	}
	return u.String()
}

func (p *Profile) vmessLink() (string, error) {
	tls := ""
	if p.Security == SecurityTLS || p.Security == SecurityReality {
		tls = string(p.Security)
	}
	fingerprint := p.Fingerprint
	if p.UnsafeFingerprint {
		fingerprint = "unsafe"
	}
	payload := map[string]any{
		"v":                    "2",
		"ps":                   p.Name,
		"add":                  p.Address,
		"port":                 strconv.Itoa(p.Port),
		"id":                   p.UUID,
		"aid":                  strconv.Itoa(p.AlterID),
		"scy":                  p.SecurityCipher,
		"net":                  p.Transport,
		"type":                 p.HeaderType,
		"host":                 p.Host,
		"path":                 p.Path,
		"serviceName":          p.ServiceName,
		"authority":            p.Authority,
		"mode":                 p.Mode,
		"xhttpMode":            p.XhttpMode,
		"seed":                 p.Seed,
		"kcpMtu":               p.KcpMtu,
		"kcpTti":               p.KcpTti,
		"xhttpExtra":           p.XhttpExtra,
		"xdriveService":        p.XdriveService,
		"xdriveSecrets":        p.XdriveSecrets,
		"xdriveExtra":          p.XdriveExtra,
		"tls":                  tls,
		"sni":                  p.SNI,
		"alpn":                 strings.Join(p.ALPN, ","),
		"fp":                   fingerprint,
		"ech":                  p.EchConfigList,
		"cipherSuites":         p.CipherSuites,
		"allowInsecure":        p.AllowInsecure,
		"echOutbound":          p.EchOutbound,
		"pbk":                  p.PublicKey,
		"sid":                  p.ShortID,
		"spx":                  p.SpiderX,
		"pqv":                  p.Mldsa65Verify,
		"dialMode":             p.DialMode,
		"tcpUserTimeout":       p.TCPUserTimeout,
		"targetStrategy":       p.TargetStrategy,
		"browserDialer":        p.BrowserDialer,
		"finalMask":            p.FinalMask,
		"curvePreferences":     p.CurvePreferences,
		"sessionResumption":    p.SessionResumption,
		"verifyPeerCertByName": p.VerifyPeerCertByName,
		"pinnedCA256":          p.PinnedCA256,
	}
	for key, value := range p.ExtraJSON {
		if _, exists := payload[key]; !exists {
			payload[key] = value
		}
	}
	raw, err := json.Marshal(payload)
	if err != nil {
		return "", err
	}
	return "vmess://" + base64.StdEncoding.EncodeToString(raw), nil
}

func (p *Profile) ssLink() string {
	userinfo := base64.RawURLEncoding.EncodeToString([]byte(p.Method + ":" + p.Password))
	link := "ss://" + userinfo + "@" + net.JoinHostPort(p.Address, strconv.Itoa(p.Port))
	if q := p.query(); len(q) > 0 {
		link += "/?" + q.Encode()
	}
	if p.Name != "" {
		link += "#" + url.PathEscape(p.Name)
	}
	return link
}

func (p *Profile) proxyLink(scheme string) string {
	u := &url.URL{
		Scheme:   scheme,
		Host:     net.JoinHostPort(p.Address, strconv.Itoa(p.Port)),
		RawQuery: p.query().Encode(),
		Fragment: p.Name,
	}
	if p.Username != "" || p.Password != "" {
		u.User = url.UserPassword(p.Username, p.Password)
	}
	return u.String()
}

func (p *Profile) wireguardLink() string {
	q := url.Values{}
	set := func(key, value string) {
		if value != "" {
			q.Set(key, value)
		}
	}
	set("publickey", p.PublicKey)
	set("presharedkey", p.WgPresharedKey)
	set("address", p.WgInterfaceAddress)
	set("reserved", p.WgReserved)
	if p.WgMtu > 0 {
		q.Set("mtu", strconv.Itoa(p.WgMtu))
	}
	set("dns", p.WgDns)
	set("dialMode", p.DialMode)
	set("finalMask", p.FinalMask)
	for k, v := range p.Extra {
		if q.Get(k) == "" {
			q.Set(k, v)
		}
	}
	u := &url.URL{
		Scheme:   "wireguard",
		User:     url.User(p.Password),
		Host:     net.JoinHostPort(p.Address, strconv.Itoa(p.Port)),
		RawQuery: q.Encode(),
		Fragment: p.Name,
	}
	return u.String()
}
