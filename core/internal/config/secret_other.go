//go:build !windows && !linux

package config

// macOS and other platforms: the core may run outside the GUI user's
// session, so it cannot rely on that user's Keychain; the data key
// lives in a 0600 file beside config.json (package 7, documented in
// docs/xray-engine.md). The app's own license storage does use the
// Keychain.
func wrapDataKey(dir string, key []byte) (string, error) {
	return wrapDataKeyFile(dir, key)
}

func unwrapDataKey(dir, wrapped string) ([]byte, error) {
	return unwrapDataKeyFile(dir, wrapped)
}
