package tunservice

import (
	"context"
	"errors"
	"net/netip"
	"os/exec"
	"strconv"
	"strings"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
)

// ownerProgram is the identity of the program of the program whose socket has source as
// its local address: lsof lists the sockets on source's port (the service
// runs as root, so it may look at every program's), and the one whose
// local address is source gives the process.
func ownerProgram(udp bool, source netip.AddrPort) (programOwner, error) {
	proto := "TCP"
	if udp {
		proto = "UDP"
	}
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	// -Fpn: a p<pid> line per process, then an n<address> line per socket.
	// lsof exits 1 when nothing matches; the output is what matters.
	out, _ := exec.CommandContext(ctx, "/usr/sbin/lsof", "-nP", "-Fpn",
		"-i"+proto+":"+strconv.Itoa(int(source.Port()))).Output()
	pid, ok := lsofOwner(out, udp, source)
	if !ok {
		return programOwner{}, errors.New("no socket has this address")
	}
	path, start, err := tunapi.ProcessIdentity(uint32(pid))
	return programOwner{pid: uint32(pid), path: path, start: start}, err
}

// lsofOwner finds, in lsof -Fpn output, the process whose socket's local
// address is source; for UDP also one bound to any address on its port.
func lsofOwner(out []byte, udp bool, source netip.AddrPort) (int, bool) {
	pid := 0
	for _, line := range strings.Split(string(out), "\n") {
		if len(line) < 2 {
			continue
		}
		switch line[0] {
		case 'p':
			pid, _ = strconv.Atoi(line[1:])
		case 'n':
			if pid <= 0 {
				continue
			}
			local, _, _ := strings.Cut(line[1:], "->")
			if lsofLocal(local, udp, source) {
				return pid, true
			}
		}
	}
	return 0, false
}

// lsofLocal reports whether a socket's local address as lsof prints it
// (198.18.0.1:50000, [fdfe::1]:50000, *:50000) is source.
func lsofLocal(local string, udp bool, source netip.AddrPort) bool {
	if udp && local == "*:"+strconv.Itoa(int(source.Port())) {
		return true
	}
	addr, err := netip.ParseAddrPort(local)
	if err != nil || addr.Port() != source.Port() {
		return false
	}
	return addr.Addr().Unmap() == source.Addr().Unmap()
}
