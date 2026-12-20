package warp

import (
	"os"
	"path/filepath"
	"runtime"
	"sync/atomic"
)

// The Psiphon helper packaged with the engine. Desktop layouts keep it in a
// pt folder beside the engine (core/pt/psiphon-tunnel-core[.exe] on
// Windows/Linux, Contents/MacOS/pt/psiphon-tunnel-core in the macOS bundle);
// Android keeps it beside libaether.so as libpsiphon.so in the app's native
// library folder, the only place Android unpacks executables the app may run.
//
// Package 1 only packages the helper and pins these paths: nothing starts it
// yet, and there is no Psiphon connection mode.
var helperBinary atomic.Pointer[string]

// SetHelperBinary sets where the helper is (the phone app may pass its native
// library folder's libpsiphon.so). Empty restores the derived path.
func SetHelperBinary(path string) { helperBinary.Store(&path) }

// HelperFileName is the helper's packaged file name on this platform.
func HelperFileName() string {
	switch runtime.GOOS {
	case "windows":
		return HelperName + ".exe"
	case "android":
		return "libpsiphon.so"
	default:
		return HelperName
	}
}

// engineDir is the folder the engine lives in, whether or not the engine
// file itself is present: the SetBinary folder, else beside the core's
// executable.
func engineDir() string {
	if p := binary.Load(); p != nil && *p != "" {
		return filepath.Dir(*p)
	}
	if exe, err := os.Executable(); err == nil {
		return filepath.Dir(exe)
	}
	return ""
}

// HelperPath is where the helper is expected, present or not. Desktop: the
// pt folder beside the engine. Android (engine set to libaether.so): the
// same native library folder, as libpsiphon.so.
func HelperPath() string {
	if p := helperBinary.Load(); p != nil && *p != "" {
		return *p
	}
	dir := engineDir()
	if dir == "" {
		return ""
	}
	if runtime.GOOS == "android" {
		return filepath.Join(dir, HelperFileName())
	}
	return filepath.Join(dir, HelperRelativeDir, HelperFileName())
}

// HelperBinary is the helper's path, and whether it is there.
func HelperBinary() (string, bool) {
	path := HelperPath()
	if path == "" {
		return "", false
	}
	info, err := os.Stat(path)
	return path, err == nil && !info.IsDir()
}

// HelperAvailable reports whether this build carries the helper.
func HelperAvailable() bool {
	_, ok := HelperBinary()
	return ok
}

// CapabilityPath is where the engine archive's capability.json is packaged
// beside the engine (macOS keeps it in Contents/Resources instead; see
// scripts/build-macos.sh). Present or not.
func CapabilityPath() string {
	dir := engineDir()
	if dir == "" {
		return ""
	}
	return filepath.Join(dir, "capability.json")
}

// LicensesDir is where the engine archive's LICENSES folder is packaged
// beside the engine (macOS: Contents/Resources/aether/LICENSES).
func LicensesDir() string {
	dir := engineDir()
	if dir == "" {
		return ""
	}
	return filepath.Join(dir, "LICENSES")
}
