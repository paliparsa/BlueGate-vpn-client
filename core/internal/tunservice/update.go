package tunservice

import (
	"errors"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/signing"
)

// Updates and clients of the service must be signed with the key built into
// it (signing.Key): the release key for a release build, whose private half
// only CI holds; a developer key for a local build. Without one the service
// takes no updates and is replaced by installing it again, as an
// administrator. A signature is required because the service runs with the
// system's rights and any user who may talk to it could otherwise make it
// run or obey their program.

// SignatureFile is signing.SignatureFile.
func SignatureFile(exe string) string { return signing.SignatureFile(exe) }

// readSigned reads the executable at path and checks it against its
// signature file and the built-in key. The bytes and signature returned are
// the ones checked: the file may change afterwards, the copy may not.
func readSigned(path string) ([]byte, []byte, error) {
	if !signing.Available() {
		return nil, nil, errors.New("this build of the service takes no updates; install the new one instead")
	}
	return signing.ReadVerifiedExecutable(path)
}
