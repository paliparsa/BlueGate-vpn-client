package tunapi

import (
	"errors"
	"fmt"
	"net"
	"unsafe"

	"golang.org/x/sys/unix"
)

// SocketPath is the service's socket, in a folder only root may write to.
const SocketPath = "/var/run/bluegate-vpn-tun.sock"

// LaunchdLabel is the service's launchd job.
const LaunchdLabel = "com.bluegate.firefoxvpn.tun"

// ServiceFile is the service's launchd job file.
const ServiceFile = "/Library/LaunchDaemons/" + LaunchdLabel + ".plist"

// peer asks the kernel who is at the other end of c.
func peer(c net.Conn) (peerInfo, error) {
	var p peerInfo
	err := fdOf(c, func(fd int) error {
		cred, err := unix.GetsockoptXucred(fd, unix.SOL_LOCAL, unix.LOCAL_PEERCRED)
		if err != nil {
			return err
		}
		pid, err := unix.GetsockoptInt(fd, unix.SOL_LOCAL, unix.LOCAL_PEERPID)
		if err != nil {
			return err
		}
		p = peerInfo{uid: cred.Uid, pid: int32(pid)}
		return nil
	})
	return p, err
}

// ProcessPath is the executable of process pid from proc_pidpath. It must
// not use kern.procargs2: argv[0] there is chosen by the caller of exec and
// can name the genuine BlueGate executable while running another program.
func ProcessPath(pid uint32) (string, error) {
	const (
		sysProcInfo         = 336
		procInfoCallPidInfo = 2
		procPidPathInfo     = 11
		procPidPathInfoSize = 4096
	)
	buf := make([]byte, procPidPathInfoSize)
	n, _, errno := unix.Syscall6(sysProcInfo, procInfoCallPidInfo, uintptr(pid),
		procPidPathInfo, 0, uintptr(unsafe.Pointer(&buf[0])), uintptr(len(buf)))
	if errno != 0 {
		return "", errno
	}
	if n == 0 || n > uintptr(len(buf)) {
		return "", errors.New("no executable path")
	}
	path := string(buf[:n])
	// proc_pidpath returns a NUL-terminated string; some kernels include the
	// terminator in the returned length.
	for len(path) > 0 && path[len(path)-1] == 0 {
		path = path[:len(path)-1]
	}
	if path == "" {
		return "", errors.New("no executable path")
	}
	return path, nil
}

// ProcessIdentity is the executable path and kernel start time of pid.
// Together they distinguish a reused PID from the process that owned a UDP
// socket.
func ProcessIdentity(pid uint32) (string, string, error) {
	path, err := ProcessPath(pid)
	if err != nil {
		return "", "", err
	}
	kp, err := unix.SysctlKinfoProc("kern.proc.pid", int(pid))
	if err != nil {
		return "", "", err
	}
	start := kp.Proc.P_starttime
	return path, fmt.Sprintf("%d.%06d", start.Sec, start.Usec), nil
}
