package tunservice

import (
	"crypto/ed25519"
	"os"
	"path/filepath"
	"runtime"
	"testing"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/signing"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
)

func TestClientRolesAreExactExecutableNames(t *testing.T) {
	core, tun := "bluegate-vpn-core", tunapi.ExeName
	if runtime.GOOS == "windows" {
		core += ".exe"
	}
	dir := t.TempDir()
	if got := clientRoleForPath(filepath.Join(dir, core)); got != roleCore {
		t.Fatalf("core role %v", got)
	}
	if got := clientRoleForPath(filepath.Join(dir, tun)); got != roleTun {
		t.Fatalf("tun role %v", got)
	}
	for _, name := range []string{"evil", core + ".bak", "x" + core} {
		if got := clientRoleForPath(filepath.Join(dir, name)); got != roleNone {
			t.Errorf("%s role %v, want none", name, got)
		}
	}
}

func TestSignedClientIdentityRequiresValidSignature(t *testing.T) {
	pub, priv, _ := ed25519.GenerateKey(nil)
	_, other, _ := ed25519.GenerateKey(nil)
	withKey(t, pub)
	dir := t.TempDir()
	coreName := "bluegate-vpn-core"
	if runtime.GOOS == "windows" {
		coreName += ".exe"
	}
	path := filepath.Join(dir, coreName)
	data := []byte("signed core")
	if err := os.WriteFile(path, data, 0o600); err != nil {
		t.Fatal(err)
	}
	// Missing signature.
	if err := verifyRunningExecutable(0, path); err == nil {
		t.Fatal("unsigned core accepted")
	}
	// Wrong key.
	signed := signedFile(t, data, other)
	_ = signed
	// Write a signature by the wrong key beside this core.
	wrong := signedFile(t, data, other)
	sig, err := os.ReadFile(SignatureFile(wrong))
	if err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(SignatureFile(path), sig, 0o600); err != nil {
		t.Fatal(err)
	}
	if err := verifyRunningExecutable(0, path); err == nil {
		t.Fatal("core signed by another key accepted")
	}
	// Correct key. On Linux verifyRunningExecutable reads /proc/<pid>/exe,
	// so use the path-based signed reader there; other platforms use it too.
	good := signedFile(t, data, priv)
	sig, err = os.ReadFile(SignatureFile(good))
	if err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(SignatureFile(path), sig, 0o600); err != nil {
		t.Fatal(err)
	}
	if runtime.GOOS != "linux" {
		if err := verifyRunningExecutable(0, path); err != nil {
			t.Fatalf("signed core refused: %v", err)
		}
	} else if _, _, err := readSigned(path); err != nil {
		t.Fatalf("signed core refused: %v", err)
	}
	// Tamper after signing.
	if err := os.WriteFile(path, []byte("tampered"), 0o600); err != nil {
		t.Fatal(err)
	}
	if _, _, err := readSigned(path); err == nil {
		t.Fatal("tampered core accepted")
	}
}

func TestUnsignedBuildIsExplicitlyUnsigned(t *testing.T) {
	old := signing.Key
	signing.Key = ""
	t.Cleanup(func() { signing.Key = old })
	if data, sig, err := verifySelfForInstall(); data != nil || sig != nil || err != nil {
		t.Fatalf("unsigned install self-check = %v %v %v", data, sig, err)
	}
}
