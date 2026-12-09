package tunservice

import (
	"errors"
	"fmt"
	"net"
	"os"
	"path/filepath"
	"runtime"
	"strings"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/signing"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
)

// clientRole is what a verified TUN client may ask for. The core owns TUN
// sessions and may ask for a signed service update. The TUN executable may
// ask for an update; uninstall additionally needs an administrator/root peer
// (Server.privileged), so merely executing the genuine TUN binary as the
// ordinary user cannot delete the service.
type clientRole int

const (
	roleNone clientRole = iota
	roleCore
	roleTun
	// roleUnsigned is only for a build with no signing key (a developer
	// build). It preserves local development, but is not a release trust
	// boundary and is reported as such.
	roleUnsigned
)

func clientRoleForPath(path string) clientRole {
	name := filepath.Base(strings.TrimSuffix(path, " (deleted)"))
	core, tun := "bluegate-vpn-core", tunapi.ExeName
	if runtime.GOOS == "windows" {
		core += ".exe"
		if strings.EqualFold(name, core) {
			return roleCore
		}
		if strings.EqualFold(name, tun) {
			return roleTun
		}
		return roleNone
	}
	switch name {
	case core:
		return roleCore
	case tun:
		return roleTun
	default:
		return roleNone
	}
}

// verifyClientProcess identifies the process at the other end of raw. In a
// signed build its executable must have the exact core/TUN name and a valid
// project signature. Checking only the installed user's UID/SID was the C5
// hole: every program of that user could redirect all traffic or remove the
// service.
func verifyClientProcess(raw net.Conn) (clientRole, string, error) {
	pid, err := tunapi.ClientProcess(raw)
	if err != nil {
		return roleNone, "", err
	}
	path, err := tunapi.ProcessPath(pid)
	if err != nil {
		return roleNone, "", err
	}
	path = strings.TrimSuffix(path, " (deleted)")
	if !signing.Available() {
		return roleUnsigned, path, nil
	}
	role := clientRoleForPath(path)
	if role == roleNone {
		return roleNone, path, fmt.Errorf("%s is not a BlueGate core or TUN executable", path)
	}
	if err := verifyRunningExecutable(pid, path); err != nil {
		return roleNone, path, err
	}
	return role, path, nil
}

// verifySelfForInstall returns the exact bytes/signature an elevated install
// may copy. A signed build refuses to install an unsigned or tampered copy
// of itself. An unsigned developer build returns nil,nil and keeps the old
// local-development behavior.
func verifySelfForInstall() (data, sig []byte, err error) {
	self, err := os.Executable()
	if err != nil {
		return nil, nil, err
	}
	if !signing.Available() {
		return nil, nil, nil
	}
	if clientRoleForPath(self) != roleTun {
		return nil, nil, errors.New("the TUN installer is not the BlueGate TUN executable")
	}
	return readSigned(self)
}
