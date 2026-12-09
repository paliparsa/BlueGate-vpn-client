package tunservice

import (
	"errors"
	"net/netip"

	"github.com/sagernet/sing/common/winiphlpapi"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
)

// ownerProgram is the identity of the program of the program whose socket has source as
// its local address: its process from Windows' table of sockets, by owner.
func ownerProgram(udp bool, source netip.AddrPort) (programOwner, error) {
	network := "tcp"
	if udp {
		network = "udp"
	}
	pid, err := winiphlpapi.FindPid(network, source)
	if err != nil {
		return programOwner{}, err
	}
	if pid == 0 || pid == 4 {
		return programOwner{}, errors.New("a connection of the system itself")
	}
	path, start, err := tunapi.ProcessIdentity(pid)
	return programOwner{pid: pid, path: path, start: start}, err
}
