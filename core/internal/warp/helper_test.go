package warp

import (
	"os"
	"path/filepath"
	"runtime"
	"testing"
)

func TestHelperPathBesideEngineInPt(t *testing.T) {
	dir := t.TempDir()
	engine := filepath.Join(dir, "aether")
	if runtime.GOOS == "windows" {
		engine += ".exe"
	}
	SetBinary(engine)
	SetHelperBinary("")
	t.Cleanup(func() { SetBinary(""); SetHelperBinary("") })

	want := filepath.Join(dir, "pt", HelperFileName())
	if runtime.GOOS == "android" {
		want = filepath.Join(dir, "libpsiphon.so")
	}
	if got := HelperPath(); got != want {
		t.Fatalf("HelperPath %q, want %q", got, want)
	}
	if HelperAvailable() {
		t.Fatal("helper reported available before it exists")
	}
	if err := os.MkdirAll(filepath.Dir(want), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(want, []byte("helper"), 0o755); err != nil {
		t.Fatal(err)
	}
	if path, ok := HelperBinary(); !ok || path != want {
		t.Fatalf("HelperBinary %q %v, want %q true", path, ok, want)
	}
	if got := CapabilityPath(); got != filepath.Join(dir, "capability.json") {
		t.Fatalf("CapabilityPath %q", got)
	}
	if got := LicensesDir(); got != filepath.Join(dir, "LICENSES") {
		t.Fatalf("LicensesDir %q", got)
	}
}
