//go:build windows

package tunapi

import (
	"os"
	"path/filepath"
	"strings"

	"golang.org/x/sys/windows/svc"
	"golang.org/x/sys/windows/svc/mgr"
)

func platformInspect() InstalledInfo {
	m, err := mgr.Connect()
	if err != nil {
		return InstalledInfo{Problem: "cannot read the Windows service list: " + err.Error()}
	}
	defer m.Disconnect()
	s, err := m.OpenService(ServiceName)
	if err != nil {
		return InstalledInfo{}
	}
	defer s.Close()
	info := InstalledInfo{Installed: true}
	cfg, err := s.Config()
	if err != nil {
		info.Problem = "cannot read the TUN service registration: " + err.Error()
		return info
	}
	info.BinaryPath = binaryFromCommand(cfg.BinaryPathName)
	if expected := filepath.Join(os.Getenv("ProgramFiles"), "BlueGate VPN", ExeName); !strings.EqualFold(info.BinaryPath, expected) {
		info.Problem = "the TUN service points at an unexpected binary: " + info.BinaryPath
		return info
	}
	if st, err := s.Query(); err != nil {
		info.Problem = "cannot read the TUN service state: " + err.Error()
	} else if st.State != svc.Running {
		info.Problem = "the TUN service is installed but not running"
	}
	return info
}

// binaryFromCommand takes the executable out of a service command line:
// "C:\Program Files\...\bluegate-vpn-tun.exe" run, or unquoted.
func binaryFromCommand(command string) string {
	command = strings.TrimSpace(command)
	if strings.HasPrefix(command, `"`) {
		if end := strings.Index(command[1:], `"`); end >= 0 {
			return command[1 : 1+end]
		}
	}
	if fields := strings.Fields(command); len(fields) > 0 {
		return fields[0]
	}
	return ""
}
