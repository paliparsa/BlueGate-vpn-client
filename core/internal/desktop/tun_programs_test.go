package desktop

import (
	"os"
	"path/filepath"
	"runtime"
	"slices"
	"testing"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/warp"
)

// The engine and its Psiphon helper bypass the TUN by exact canonical path
// only: a symlink to the engine resolves to the real file, the helper is the
// pt/ file beside it, and a same-name program elsewhere is not added.
func TestTunProgramsIncludeEngineAndHelperByCanonicalPath(t *testing.T) {
	dir := t.TempDir()
	engineName := "aether"
	helperName := warp.HelperName
	if runtime.GOOS == "windows" {
		engineName += ".exe"
		helperName += ".exe"
	}
	engine := filepath.Join(dir, engineName)
	helper := filepath.Join(dir, "pt", helperName)
	if err := os.MkdirAll(filepath.Dir(helper), 0o755); err != nil {
		t.Fatal(err)
	}
	for _, path := range []string{engine, helper} {
		if err := os.WriteFile(path, []byte("x"), 0o755); err != nil {
			t.Fatal(err)
		}
	}
	enginePath := engine
	if runtime.GOOS != "windows" {
		link := filepath.Join(dir, "aether-link")
		if err := os.Symlink(engine, link); err == nil {
			enginePath = link
		}
	}
	warp.SetBinary(enginePath)
	warp.SetHelperBinary("")
	t.Cleanup(func() { warp.SetBinary(""); warp.SetHelperBinary("") })

	got := tunPrograms([]config.TunProgram{
		{Name: helperName, Path: helper, UDPOnly: true}, // must widen, not duplicate
		{Name: "steam.exe", Path: filepath.Join(dir, "Games", "steam.exe")},
	})
	want := []tunapi.Program{
		{Name: helperName, Path: tunapi.CanonicalProgramPath(helper)},
		{Name: "steam.exe", Path: tunapi.CanonicalProgramPath(filepath.Join(dir, "Games", "steam.exe"))},
		{Name: engineName, Path: tunapi.CanonicalProgramPath(engine)},
	}
	if !slices.Equal(got, want) {
		t.Fatalf("tunPrograms %+v, want %+v", got, want)
	}
	for _, p := range got {
		if p.Path == "" || tunapi.CanonicalProgramPath(p.Path) != p.Path {
			t.Fatalf("non-canonical bypass path %+v", p)
		}
	}
}
