package mobile

import (
	"encoding/json"
	"fmt"
	"path/filepath"
	"strconv"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/securefile"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/xrayengine"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/xrayprofile"
)

// The Xray engine (docs/xray-engine.md): a second connection engine beside
// the Mozilla daemon, run in this same library. The app's VpnService/TUN
// forwards to its loopback socks inbound (XrayTunConfig); outbound sockets
// are protected through the callback below so they never loop into the VPN.

var xray = &xrayengine.Engine{}

// XrayProtector is implemented by the app (CoreService): Protect marks a
// socket fd as outside the VPN (VpnService.protect).
type XrayProtector interface {
	Protect(fd int64) bool
}

// SetXrayProtector registers the app's protect callback with Xray's dialer
// controller. Call before StartXray; nil clears it.
func SetXrayProtector(p XrayProtector) error {
	if p == nil {
		return xrayengine.SetProtector(nil)
	}
	return xrayengine.SetProtector(func(fd int) bool { return p.Protect(int64(fd)) })
}

// StartXray starts the engine for one share link (vless/vmess/trojan/ss),
// replacing any instance already running, with default options.
func StartXray(link string) error { return xray.StartLink(link) }

// StartXrayWithOptions is StartXray with the user's Xray settings
// (package 6) as JSON: {"routing":"global|bypass-lan|bypass-cn-ir",
// "remote_dns":"", "sniffing":true, "mux":false}. Routing rules are
// explicit, so no geoip/geosite files are needed on Android.
func StartXrayWithOptions(link, optionsJSON string) error {
	var options xrayengine.Options
	if optionsJSON != "" {
		if err := json.Unmarshal([]byte(optionsJSON), &options); err != nil {
			return fmt.Errorf("xray options: %w", err)
		}
	}
	return xray.StartLinkWithOptions(link, options)
}

// StartXrayConfig starts the engine with a ready Xray JSON config.
func StartXrayConfig(configJSON string) error { return xray.Start([]byte(configJSON)) }

// StopXray shuts the engine down; safe when not running.
func StopXray() { xray.Stop() }

// XrayRunning reports whether the engine is up.
func XrayRunning() bool { return xray.Running() }

// XrayConnected reports whether a probe through the engine has
// actually carried traffic.
func XrayConnected() bool { return xray.Connected() }

// XrayProbeError is why the probe gave up, "" while it runs or passed.
func XrayProbeError() string { return xray.ProbeError() }

// XrayStats is the proxy outbound's totals since start, "up,down" bytes;
// "0,0" while stopped. Same shape as Speed for the app's parsers.
func XrayStats() string {
	up, down := xray.Stats()
	return strconv.FormatInt(up, 10) + "," + strconv.FormatInt(down, 10)
}

// ValidateXrayLink checks a share link parses and its generated config
// builds, without starting the engine.
func ValidateXrayLink(link string) error {
	p, err := xrayprofile.ParseLink(link)
	if err != nil {
		return err
	}
	cfg, err := xrayprofile.BuildConfig(p, xrayprofile.ConfigOptions{SocksPort: xrayengine.SocksPort})
	if err != nil {
		return err
	}
	return xrayengine.ValidateConfig(cfg)
}

// ValidateXrayConfig checks a JSON config parses and builds, without
// starting the engine.
func ValidateXrayConfig(configJSON string) error {
	return xrayengine.ValidateConfig([]byte(configJSON))
}

// XrayDelay times an HTTP request through a throwaway instance for the
// link (the profile ping test), in milliseconds.
func XrayDelay(link string) (int64, error) {
	return xrayengine.MeasureDelay(link, 12*time.Second)
}

// XrayTunConfig writes hev-socks5-tunnel's configuration pointing at the
// Xray socks inbound instead of the Mozilla core's TUN listener, and
// returns the file's path (the app runs the library with it, as TunConfig).
// The daemon need not run; the file lives in the core's data folder.
func XrayTunConfig(dataDir string, mtu int32) (string, error) {
	// The inbound's per-start login (the engine is started before
	// the tunnel, CoreService.kt); without it hev-socks5-tunnel
	// would be refused by our own inbound.
	user, password := xray.SocksCredentials()
	config, err := tun2socksConfig(mtu, fmt.Sprintf("127.0.0.1:%d", xrayengine.SocksPort), user, password)
	if err != nil {
		return "", err
	}
	file := filepath.Join(dataDir, "tun2socks-xray.yml")
	if err := securefile.WritePrivate(file, []byte(config)); err != nil {
		return "", err
	}
	return file, nil
}
