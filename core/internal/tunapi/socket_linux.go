package tunapi

import (
	"errors"
	"net"
	"os"
	"strconv"
	"strings"

	"golang.org/x/sys/unix"
)

// SocketPath is the service's socket, in a folder only root may write to.
const SocketPath = "/run/bluegate-vpn-tun.sock"

// ServiceFile is the service's systemd unit.
const ServiceFile = "/etc/systemd/system/" + ServiceName + ".service"

// peer asks the kernel who is at the other end of c.
func peer(c net.Conn) (peerInfo, error) {
	var p peerInfo
	err := fdOf(c, func(fd int) error {
		cred, err := unix.GetsockoptUcred(fd, unix.SOL_SOCKET, unix.SO_PEERCRED)
		if err != nil {
			return err
		}
		p = peerInfo{uid: cred.Uid, pid: cred.Pid}
		return nil
	})
	return p, err
}

// ProcessPath is the executable of process pid.
func ProcessPath(pid uint32) (string, error) {
	return os.Readlink("/proc/" + strconv.FormatUint(uint64(pid), 10) + "/exe")
}

// ProcessIdentity is the executable path and kernel start time of pid.
// Together they distinguish a reused PID from the process that owned a UDP
// socket.
func ProcessIdentity(pid uint32) (string, string, error) {
	path, err := ProcessPath(pid)
	if err != nil {
		return "", "", err
	}
	data, err := os.ReadFile("/proc/" + strconv.FormatUint(uint64(pid), 10) + "/stat")
	if err != nil {
		return "", "", err
	}
	// comm is parenthesized and may contain spaces/parentheses; fields after
	// the final ')' start at field 3, so starttime (field 22) is index 19.
	text := string(data)
	closeParen := strings.LastIndex(text, ")")
	if closeParen < 0 {
		return "", "", errors.New("unreadable process stat")
	}
	fields := strings.Fields(text[closeParen+1:])
	if len(fields) <= 19 {
		return "", "", errors.New("unreadable process stat")
	}
	return strings.TrimSuffix(path, " (deleted)"), fields[19], nil
}
