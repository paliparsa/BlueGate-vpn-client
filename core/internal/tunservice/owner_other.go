//go:build !windows && !linux && !darwin

package tunservice

import (
	"errors"
	"net/netip"
)

// ownerProgram finds no program here: no program skips the VPN, and no
// refused UDP names one.
func ownerProgram(bool, netip.AddrPort) (programOwner, error) {
	return programOwner{}, errors.ErrUnsupported
}
