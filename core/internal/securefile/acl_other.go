//go:build !windows

package securefile

// protectPath is a no-op off Windows: the 0600/0700 modes set by the
// callers are the access control there.
func protectPath(path string, dir bool) error { return nil }
