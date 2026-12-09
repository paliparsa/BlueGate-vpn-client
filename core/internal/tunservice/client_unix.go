//go:build linux || darwin

package tunservice

import (
	"os"
	"strconv"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
)

// InstallForUser installs the service for the user running this process
// (as root through sudo, for the user who ran sudo), asking for the
// administrator's permission; prompt is the reason macOS' prompt shows.
func InstallForUser(prompt string) error {
	if _, _, err := verifySelfForInstall(); err != nil {
		return err
	}
	uid := strconv.Itoa(os.Getuid())
	if os.Geteuid() == 0 {
		if sudo := os.Getenv("SUDO_UID"); sudo != "" && uid == "0" {
			uid = sudo
		}
		return Install(uid)
	}
	return runElevated(prompt, "install-as-admin", "-user", uid)
}

// UninstallForUser removes the service as the administrator. It never uses
// the running service's socket without a prompt: any same-user process could
// execute the genuine TUN binary, so deletion needs root consent.
func UninstallForUser(prompt string) error {
	if installed, err := tunapi.Installed(); err == nil && !installed {
		return nil
	}
	if os.Geteuid() == 0 {
		return Uninstall()
	}
	return runElevated(prompt, "uninstall-as-admin")
}

// reportFile makes the file an elevated copy writes why it failed to, and
// returns a function that removes it.
func reportFile() (string, func(), error) {
	f, err := os.CreateTemp("", "bluegate-vpn-tun-*.txt")
	if err != nil {
		return "", nil, err
	}
	f.Close()
	return f.Name(), func() { os.Remove(f.Name()) }, nil
}
