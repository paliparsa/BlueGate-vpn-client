//go:build linux || darwin

package tunapi

import (
	"os"
	"path/filepath"
	"runtime"
	"strconv"
	"strings"
)

func platformInspect() InstalledInfo {
	installed, _ := Installed()
	info := InstalledInfo{Installed: installed}
	if !info.Installed {
		return info
	}
	installDir := "/opt/bluegate-vpn-tun"
	if runtime.GOOS == "darwin" {
		installDir = "/Library/Application Support/BlueGate VPN TUN"
	}
	info.BinaryPath = filepath.Join(installDir, ExeName)
	if raw, err := os.ReadFile(ServiceFile); err == nil {
		if named := binaryFromRegistration(string(raw)); named != "" && named != info.BinaryPath {
			info.BinaryPath = named
			info.Problem = "the TUN service points at an unexpected binary: " + named
			return info
		}
	} else {
		info.Problem = "cannot read the TUN service registration: " + err.Error()
		return info
	}
	// The allowed-users list beside the binary: this user must be in it,
	// or the service refuses the hello (not_allowed).
	users, err := os.ReadFile(filepath.Join(installDir, "users"))
	if err != nil {
		info.Problem = "the TUN service has no allowed-users list; reinstall it"
		return info
	}
	uid := strconv.Itoa(os.Getuid())
	for _, line := range strings.Fields(string(users)) {
		if line == uid {
			return info
		}
	}
	info.Problem = "the TUN service is not installed for this user"
	return info
}

// binaryFromRegistration takes the executable out of a systemd unit's
// ExecStart or a launchd plist's ProgramArguments.
func binaryFromRegistration(text string) string {
	for _, line := range strings.Split(text, "\n") {
		line = strings.TrimSpace(line)
		if strings.HasPrefix(line, "ExecStart=") {
			return strings.Fields(strings.TrimPrefix(line, "ExecStart="))[0]
		}
		if strings.HasPrefix(line, "<string>/") && strings.Contains(line, ExeName) {
			return strings.TrimSuffix(strings.TrimPrefix(line, "<string>"), "</string>")
		}
	}
	return ""
}
