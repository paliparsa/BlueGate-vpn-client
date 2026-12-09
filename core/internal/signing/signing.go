// Package signing checks the Ed25519 signatures of updates and of the
// desktop core/TUN executables: the releases' SHA256SUMS.txt, which the
// Windows app checks before it installs a new version of itself
// (internal/update), and the signed executables the TUN service trusts as
// its client or installs with administrator rights (internal/tunservice).
// tools/sign makes the key and the signatures.
package signing

import (
	"crypto/ed25519"
	"encoding/base64"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"
)

// Key is the base64 Ed25519 public key that updates must be signed with,
// set by the build:
//
//	-ldflags "-X github.com/paliparsa/BlueGate-vpn-client/core/internal/signing.Key=..."
//
// The release build uses the release key, whose private half only CI holds
// (the secret BLUEGATE_VPN_SIGNING_KEY); a local build may use a developer
// key. A build without one takes no updates.
var Key string

// ErrNoKey means this build has no key, so it takes no updates.
var ErrNoKey = errors.New("this build has no update key, so it takes no updates")

// Available reports whether this build can check signatures.
func Available() bool { return Key != "" }

// Verify checks sig, a base64 signature as tools/sign writes it (one line),
// over data against Key.
func Verify(data, sig []byte) error {
	if Key == "" {
		return ErrNoKey
	}
	key, err := base64.StdEncoding.DecodeString(Key)
	if err != nil || len(key) != ed25519.PublicKeySize {
		return errors.New("the build's update key is broken")
	}
	raw, err := base64.StdEncoding.DecodeString(strings.TrimSpace(string(sig)))
	if err != nil || len(raw) != ed25519.SignatureSize {
		return errors.New("the signature is unreadable")
	}
	if !ed25519.Verify(ed25519.PublicKey(key), data, raw) {
		return errors.New("the signature does not match")
	}
	return nil
}

// MaxExecutableSize bounds an executable read for signature verification.
const MaxExecutableSize = 64 << 20

// SignatureFile is where an executable's signature is: beside it, but in a
// macOS app (Contents/MacOS) in Contents/Resources, since only code may be
// in Contents/MacOS of a signed app.
func SignatureFile(exe string) string {
	dir := filepath.Dir(exe)
	if filepath.Base(dir) == "MacOS" && filepath.Base(filepath.Dir(dir)) == "Contents" {
		return filepath.Join(filepath.Dir(dir), "Resources", filepath.Base(exe)+".sig")
	}
	return exe + ".sig"
}

// ReadVerifiedExecutable reads exe and checks it against SignatureFile(exe).
// The returned bytes and signature are exactly the ones checked.
func ReadVerifiedExecutable(exe string) (data, sig []byte, err error) {
	if !Available() {
		return nil, nil, ErrNoKey
	}
	data, err = readLimited(exe, MaxExecutableSize)
	if err != nil {
		return nil, nil, err
	}
	sig, err = readLimited(SignatureFile(exe), 1024)
	if err != nil {
		return nil, nil, fmt.Errorf("the executable is not signed: %w", err)
	}
	if err := Verify(data, sig); err != nil {
		return nil, nil, fmt.Errorf("checking the executable signature: %w", err)
	}
	return data, sig, nil
}

// VerifyExecutableData checks already-read executable bytes against the
// signature file for exe. Linux uses it with bytes read from /proc/<pid>/exe,
// so the running inode—not a replacement at the same path—is verified.
func VerifyExecutableData(exe string, data []byte) error {
	if !Available() {
		return ErrNoKey
	}
	sig, err := readLimited(SignatureFile(exe), 1024)
	if err != nil {
		return fmt.Errorf("the executable is not signed: %w", err)
	}
	if err := Verify(data, sig); err != nil {
		return fmt.Errorf("checking the executable signature: %w", err)
	}
	return nil
}

func readLimited(path string, limit int64) ([]byte, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	data, err := io.ReadAll(io.LimitReader(f, limit+1))
	if err != nil {
		return nil, err
	}
	if int64(len(data)) > limit {
		return nil, fmt.Errorf("%s is too large", path)
	}
	return data, nil
}
