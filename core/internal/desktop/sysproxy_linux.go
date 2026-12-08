//go:build linux

package desktop

import (
	"encoding/json"
	"errors"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"sync"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/securefile"
)

// The desktop's proxy setting: GNOME's (gsettings org.gnome.system.proxy,
// read by GNOME, Cinnamon, Budgie, and Unity) or KDE's (kioslaverc through
// kreadconfig/kwriteconfig 5 or 6). This program sets one manual proxy for
// HTTP, HTTPS, and SOCKS (the local proxy serves all three on one port).
// The previous setting is kept in backupPath and restored when this
// program's setting is removed. Tests replace gsettings, kdeConfig and
// backupPath.
var (
	gsettings = func(args ...string) (string, error) {
		out, err := exec.Command("gsettings", args...).Output()
		return strings.TrimSpace(string(out)), err
	}
	// kdeConfig reads (write=false) or writes one kioslaverc Proxy
	// Settings key; tests replace it.
	kdeConfig = func(write bool, key, value string) (string, error) {
		for _, version := range []string{"6", "5"} {
			tool := "kreadconfig" + version
			args := []string{"--file", "kioslaverc", "--group", "Proxy Settings", "--key", key}
			if write {
				tool = "kwriteconfig" + version
				args = append(args, value)
			}
			if _, err := exec.LookPath(tool); err != nil {
				continue
			}
			out, err := exec.Command(tool, args...).Output()
			return strings.TrimSpace(string(out)), err
		}
		return "", errors.New("no kreadconfig/kwriteconfig")
	}
	backupPath = func() (string, error) {
		dir, err := os.UserConfigDir()
		if err != nil {
			return "", err
		}
		return filepath.Join(dir, "bluegate-vpn", "previous-proxy.json"), nil
	}
)

const proxySchema = "org.gnome.system.proxy"

// proxyKeys are the keys this program changes, "schema key"; mode is
// last, so the proxy is complete before it is turned on.
var proxyKeys = []string{
	proxySchema + " autoconfig-url",
	proxySchema + " ignore-hosts",
	proxySchema + ".http host", proxySchema + ".http port",
	proxySchema + ".https host", proxySchema + ".https port",
	proxySchema + ".socks host", proxySchema + ".socks port",
	proxySchema + " mode",
}

// systemProxyBypass keeps local and private addresses off the proxy.
const systemProxyBypass = "['localhost', '127.0.0.0/8', '::1', '10.0.0.0/8', '172.16.0.0/12', '192.168.0.0/16']"

// proxySetting maps each of proxyKeys to its value in GVariant text, as
// gsettings prints and reads it.
type proxySetting map[string]string

// kdeKeys are the kioslaverc keys this program changes, "kde <key>";
// ProxyType is last, so the proxy is complete before it is turned on.
var kdeKeys = []string{
	"kde Proxy Config Script", "kde NoProxyFor",
	"kde httpProxy", "kde httpsProxy", "kde socksProxy",
	"kde ProxyType",
}

func settingKeys() []string {
	if proxyBackend() == "kde" {
		return kdeKeys
	}
	return proxyKeys
}

// Support is re-checked every supportTTL instead of once for the life of
// the process: a session whose DBus or settings daemon was not ready at
// start (or a desktop that appears later) must not stay "unsupported".
const supportTTL = 30 * time.Second

var (
	supportMu      sync.Mutex
	supportBackend string
	supportChecked time.Time
)

func proxyBackend() string {
	supportMu.Lock()
	defer supportMu.Unlock()
	if !supportChecked.IsZero() && time.Since(supportChecked) < supportTTL {
		return supportBackend
	}
	supportChecked = time.Now()
	supportBackend = detectProxyBackend()
	return supportBackend
}

func detectProxyBackend() string {
	if os.Getenv("DBUS_SESSION_BUS_ADDRESS") == "" && os.Getenv("XDG_RUNTIME_DIR") == "" {
		return ""
	}
	kde := strings.Contains(strings.ToUpper(os.Getenv("XDG_CURRENT_DESKTOP")), "KDE")
	if kde {
		if _, err := kdeConfig(false, "ProxyType", ""); err == nil {
			return "kde"
		}
		return ""
	}
	if _, err := gsettings("get", proxySchema, "mode"); err == nil {
		return "gnome"
	}
	if _, err := kdeConfig(false, "ProxyType", ""); err == nil {
		return "kde"
	}
	return ""
}

func systemProxySupported() bool { return proxyBackend() != "" }

func ensureSystemProxy(string) error { return nil }

func readProxySetting() (proxySetting, error) {
	p := proxySetting{}
	for _, k := range settingKeys() {
		_, key, _ := strings.Cut(k, " ")
		var v string
		var err error
		if proxyBackend() == "kde" {
			v, err = kdeConfig(false, key, "")
		} else {
			schema, _, _ := strings.Cut(k, " ")
			v, err = gsettings("get", schema, key)
		}
		if err != nil {
			return nil, err
		}
		p[k] = v
	}
	return p, nil
}

func writeProxySetting(p proxySetting) error {
	for _, k := range settingKeys() {
		v, ok := p[k]
		if !ok {
			continue
		}
		_, key, _ := strings.Cut(k, " ")
		var err error
		if proxyBackend() == "kde" {
			_, err = kdeConfig(true, key, v)
		} else {
			schema, _, _ := strings.Cut(k, " ")
			_, err = gsettings("set", schema, key, v)
		}
		if err != nil {
			return err
		}
	}
	return nil
}

// ourSetting is the setting this program makes for the proxy at server.
func ourSetting(server string) (proxySetting, error) {
	if proxyBackend() == "kde" {
		return proxySetting{
			"kde ProxyType":           "1",
			"kde httpProxy":           "http://" + server,
			"kde httpsProxy":          "http://" + server,
			"kde socksProxy":          "socks://" + server,
			"kde NoProxyFor":          "localhost,127.0.0.0/8,::1,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16",
			"kde Proxy Config Script": "",
		}, nil
	}
	host, port, err := net.SplitHostPort(server)
	if err != nil {
		return nil, err
	}
	quoted := "'" + host + "'"
	p := proxySetting{
		proxySchema + " mode":           "'manual'",
		proxySchema + " autoconfig-url": "''",
		proxySchema + " ignore-hosts":   systemProxyBypass,
	}
	for _, kind := range []string{"http", "https", "socks"} {
		p[proxySchema+"."+kind+" host"] = quoted
		p[proxySchema+"."+kind+" port"] = port
	}
	return p, nil
}

// isOurs reports whether p is this program's setting for the proxy at
// server.
func (p proxySetting) isOurs(server string) bool {
	// The whole setting: a user who changed HTTPS, SOCKS, the bypass list
	// or the PAC meanwhile made it theirs; restore must not erase that.
	ours, err := ourSetting(server)
	return err == nil && p.equal(ours)
}

// pointsAt reports whether p sends HTTP at server, ours or a tweaked copy.
func (p proxySetting) pointsAt(server string) bool {
	if proxyBackend() == "kde" {
		return strings.HasSuffix(p["kde httpProxy"], "://"+server)
	}
	host, port, err := net.SplitHostPort(server)
	return err == nil && p[proxySchema+".http host"] == "'"+host+"'" &&
		p[proxySchema+".http port"] == port
}

func (p proxySetting) equal(q proxySetting) bool {
	for k, v := range p {
		if q[k] != v {
			return false
		}
	}
	for k, v := range q {
		if p[k] != v {
			return false
		}
	}
	return true
}

// setSystemProxy points the desktop's proxy at server, keeping the
// previous setting unless it is already this program's.
func setSystemProxy(server string) error {
	next, err := ourSetting(server)
	if err != nil {
		return err
	}
	current, err := readProxySetting()
	if err != nil {
		return err
	}
	if current.equal(next) {
		return nil
	}
	if !current.isOurs(server) {
		if err := saveBackup(current); err != nil {
			return err
		}
	}
	return writeProxySetting(next)
}

// restoreSystemProxy brings back the setting from before this program's,
// but only while the desktop's setting is still this program's (the proxy
// at server): a proxy the user chose meanwhile stays.
func restoreSystemProxy(server string) error {
	current, err := readProxySetting()
	if err != nil {
		return err
	}
	if !current.isOurs(server) {
		return nil
	}
	previous := loadBackup()
	if previous == nil || previous.isOurs(server) || previous.pointsAt(server) {
		previous = offSetting()
	}
	if err := writeProxySetting(previous); err != nil {
		return err
	}
	deleteBackup()
	return nil
}

// systemProxyTaken reports whether another program replaced this
// program's setting for the proxy at server, and what the setting points
// at now: a setup script, another proxy, or "" when it turned the proxy
// off.
func systemProxyTaken(server string) (bool, string) {
	p, err := readProxySetting()
	if err != nil || p.isOurs(server) {
		return false, ""
	}
	if proxyBackend() == "kde" {
		switch p["kde ProxyType"] {
		case "2":
			return true, p["kde Proxy Config Script"]
		case "1":
			return true, p["kde httpProxy"]
		}
		return true, ""
	}
	switch p[proxySchema+" mode"] {
	case "'auto'":
		return true, strings.Trim(p[proxySchema+" autoconfig-url"], "'")
	case "'manual'":
		return true, net.JoinHostPort(strings.Trim(p[proxySchema+".http host"], "'"), p[proxySchema+".http port"])
	}
	return true, ""
}

func offSetting() proxySetting {
	if proxyBackend() == "kde" {
		return proxySetting{"kde ProxyType": "0"}
	}
	return proxySetting{proxySchema + " mode": "'none'"}
}

// clearSystemProxy turns the desktop's proxy off, whoever set it.
func clearSystemProxy() error {
	current, err := readProxySetting()
	if err != nil {
		return err
	}
	if proxyBackend() == "kde" {
		if current["kde ProxyType"] == "0" || current["kde ProxyType"] == "" {
			return nil
		}
	} else if current[proxySchema+" mode"] == "'none'" {
		return nil
	}
	if err := writeProxySetting(offSetting()); err != nil {
		return err
	}
	deleteBackup()
	return nil
}

func saveBackup(p proxySetting) error {
	path, err := backupPath()
	if err != nil {
		return err
	}
	if err := os.MkdirAll(filepath.Dir(path), 0o700); err != nil {
		return err
	}
	data, err := json.Marshal(p)
	if err != nil {
		return err
	}
	return securefile.WritePrivate(path, data)
}

func loadBackup() proxySetting {
	path, err := backupPath()
	if err != nil {
		return nil
	}
	data, err := os.ReadFile(path)
	if err != nil {
		return nil
	}
	var p proxySetting
	if json.Unmarshal(data, &p) != nil {
		return nil
	}
	return p
}

func deleteBackup() {
	if path, err := backupPath(); err == nil {
		_ = os.Remove(path)
	}
}
