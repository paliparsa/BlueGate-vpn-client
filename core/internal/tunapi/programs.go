package tunapi

import (
	"os"
	"path/filepath"
	"runtime"
	"strings"
)

// CanonicalProgramPath is the identity used for a bypass program: an
// absolute, cleaned executable path with symlinks resolved when the file is
// present. Windows paths compare without case and without the extended-length
// prefix. Relative paths, patterns, and names are not identities and return
// "".
func CanonicalProgramPath(path string) string {
	path = strings.TrimSpace(strings.TrimSuffix(path, " (deleted)"))
	if path == "" || strings.ContainsAny(path, "*?\x00") {
		return ""
	}
	if runtime.GOOS == "windows" {
		path = strings.ReplaceAll(path, "/", `\`)
		path = strings.TrimPrefix(path, `\\?\`)
		if len(path) < 3 || path[1] != ':' || path[2] != '\\' {
			if !strings.HasPrefix(path, `\\`) {
				return ""
			}
		}
	} else if !filepath.IsAbs(path) {
		return ""
	}
	if resolved, err := filepath.EvalSymlinks(path); err == nil {
		path = resolved
	}
	path = filepath.Clean(path)
	if runtime.GOOS == "windows" {
		path = strings.TrimPrefix(path, `\\?\`)
		path = strings.ToLower(path)
	}
	return path
}

// SameProgramPath reports whether two executable paths are the same bypass
// identity.
func SameProgramPath(a, b string) bool {
	ca, cb := CanonicalProgramPath(a), CanonicalProgramPath(b)
	return ca != "" && ca == cb
}

// SystemProgram reports whether path is one of the system's own programs:
// on Windows one in its folder (its services' svchost, for one), on Linux
// and macOS a system daemon (systemd's, the clock's, mDNSResponder). Its
// UDP is no call, and no one picks it to bypass the VPN.
func SystemProgram(path string) bool {
	switch runtime.GOOS {
	case "windows":
		root := os.Getenv("SystemRoot")
		if root == "" {
			root = `C:\Windows`
		}
		prefix := strings.TrimRight(root, `\`) + `\`
		return len(path) > len(prefix) && strings.EqualFold(path[:len(prefix)], prefix)
	case "linux":
		for _, dir := range []string{"/usr/sbin/", "/sbin/", "/usr/lib/systemd/", "/lib/systemd/", "/usr/libexec/"} {
			if strings.HasPrefix(path, dir) {
				return true
			}
		}
	case "darwin":
		for _, dir := range []string{"/System/", "/usr/sbin/", "/sbin/", "/usr/libexec/"} {
			if strings.HasPrefix(path, dir) {
				return true
			}
		}
	}
	return false
}
