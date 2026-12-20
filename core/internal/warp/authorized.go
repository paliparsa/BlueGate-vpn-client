package warp

import (
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"time"
)

// ErrAuthorizedConfigMissing is the fail-closed state until package 3
// delivers a signed authorized config from the shop. No placeholder or
// internal Psiphon identity is ever substituted.
var ErrAuthorizedConfigMissing = &Error{
	Code: "authorized_config_missing",
	Msg:  "Psiphon is not available yet: no authorized configuration",
}

// AuthorizedConfig is what a higher layer (package 3: shop-signed payload,
// verified there) hands the core. Raw is the issued Psiphon config object;
// the core sanitizes it before the engine ever sees it, because Aether
// overlays the file onto its own config and fields such as
// LimitTunnelProtocols, DisableTactics, ClientPlatform, listen interface
// or upstream proxy must not be controllable by the payload.
type AuthorizedConfig struct {
	Raw           []byte
	ServerEntries []byte // optional issued entries, opaque
	ExpiresAt     time.Time
}

// AuthorizedProvider supplies the authorized config, or
// ErrAuthorizedConfigMissing. Package 2 ships no provider: Psiphon routes
// fail closed in normal builds.
type AuthorizedProvider func() (AuthorizedConfig, error)

// allowedAuthorizedFields are the issued identity/server-list fields the
// engine needs. Everything else is dropped.
var allowedAuthorizedFields = map[string]bool{
	"PropagationChannelId":               true,
	"SponsorId":                          true,
	"RemoteServerListURLs":               true,
	"RemoteServerListSignaturePublicKey": true,
	"ObfuscatedServerListRootURLs":       true,
	"RemoteServerListDownloadFilename":   true,
	"ServerEntrySignaturePublicKey":      true,
}

var requiredAuthorizedFields = []string{
	"PropagationChannelId", "SponsorId",
	"RemoteServerListURLs", "RemoteServerListSignaturePublicKey",
}

// SanitizeAuthorizedConfig parses raw, keeps only allowlisted issued
// fields, and rejects missing/placeholder identity. It returns the clean
// JSON to write privately for the engine.
func SanitizeAuthorizedConfig(raw []byte) ([]byte, error) {
	var obj map[string]json.RawMessage
	if err := json.Unmarshal(raw, &obj); err != nil || obj == nil {
		return nil, &Error{Code: "authorized_config_invalid", Msg: "the authorized Psiphon configuration is not valid"}
	}
	clean := map[string]json.RawMessage{}
	for k, v := range obj {
		if allowedAuthorizedFields[k] {
			clean[k] = v
		}
	}
	for _, k := range requiredAuthorizedFields {
		v, ok := clean[k]
		if !ok || len(v) == 0 || string(v) == "null" || string(v) == `""` || string(v) == "[]" {
			return nil, &Error{Code: "authorized_config_invalid", Msg: "the authorized Psiphon configuration is incomplete"}
		}
		var s string
		if json.Unmarshal(v, &s) == nil {
			low := strings.ToLower(s)
			if strings.Contains(low, "placeholder") || strings.Contains(low, "example") || strings.Contains(low, "changeme") {
				return nil, &Error{Code: "authorized_config_invalid", Msg: "the authorized Psiphon configuration is incomplete"}
			}
		}
	}
	return json.Marshal(clean)
}

// writeAuthorizedFiles writes the sanitized config (and entries) into dir
// with private permissions and returns their paths. Caller removes them
// on stop. dir is created 0700.
func writeAuthorizedFiles(dir string, ac AuthorizedConfig) (configPath, entriesPath string, err error) {
	if !ac.ExpiresAt.IsZero() && time.Now().After(ac.ExpiresAt) {
		return "", "", &Error{Code: "authorized_config_expired", Msg: "the authorized Psiphon configuration has expired"}
	}
	clean, err := SanitizeAuthorizedConfig(ac.Raw)
	if err != nil {
		return "", "", err
	}
	if err := os.MkdirAll(dir, 0o700); err != nil {
		return "", "", err
	}
	_ = os.Chmod(dir, 0o700)
	configPath = filepath.Join(dir, "psiphon-authorized.json")
	if err := writePrivate(configPath, clean); err != nil {
		return "", "", err
	}
	if len(ac.ServerEntries) > 0 {
		entriesPath = filepath.Join(dir, "psiphon-server-entries")
		if err := writePrivate(entriesPath, ac.ServerEntries); err != nil {
			_ = os.Remove(configPath)
			return "", "", err
		}
	}
	return configPath, entriesPath, nil
}

func writePrivate(path string, data []byte) error {
	tmp := path + ".tmp"
	if err := os.WriteFile(tmp, data, 0o600); err != nil {
		return err
	}
	_ = os.Chmod(tmp, 0o600)
	if err := os.Rename(tmp, path); err != nil {
		_ = os.Remove(tmp)
		return err
	}
	return nil
}

var errNoProvider = errors.New("no authorized config provider")
