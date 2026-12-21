package warp

import (
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"time"
)

// ErrAuthorizedConfigMissing is returned by a dedicated-config provider
// when no dedicated config has been delivered. The session manager then
// falls back to the built-in public bootstrap (below); it never invents
// a dedicated identity.
var ErrAuthorizedConfigMissing = &Error{
	Code: "authorized_config_missing",
	Msg:  "Psiphon is not available yet: no authorized configuration",
}

// ConfigSource distinguishes the built-in public bootstrap from a future
// dedicated (shop-delivered) config. Only core code can set it: no API,
// settings field, backup, or user input can claim the public source, so
// a user-supplied placeholder config is still rejected.
type ConfigSource string

const (
	SourcePublicBootstrap ConfigSource = "public-bootstrap"
	SourceDedicated       ConfigSource = "dedicated"
)

// AuthorizedConfig is what a provider hands the core. Raw is the Psiphon
// config object; the core sanitizes it before the engine ever sees it,
// because Aether overlays the file onto its own config and fields such as
// LimitTunnelProtocols, DisableTactics, ClientPlatform, listen interface
// or upstream proxy must not be controllable by the payload.
type AuthorizedConfig struct {
	Raw           []byte
	ServerEntries []byte // optional issued entries, opaque
	ExpiresAt     time.Time
	Source        ConfigSource
}

// AuthorizedProvider supplies a dedicated config, or
// ErrAuthorizedConfigMissing to fall back to the public bootstrap.
type AuthorizedProvider func() (AuthorizedConfig, error)

// Public bootstrap values from pinned CluvexStudio/Aether v2.5.0
// (aether/src/psiphon.rs), the same public values PattNG relies on.
// These are NOT a dedicated or authorized BlueGate config: the IDs are
// upstream placeholders and the server list is public. They are kept in
// core only — never shown, copied, exported, backed up, or logged — and
// a dedicated provider overrides them when one is delivered.
const (
	publicBootstrapID      = "FFFFFFFFFFFFFFFF"
	publicBootstrapListURL = "aHR0cHM6Ly9zMy5hbWF6b25hd3MuY29tLy9wc2lwaG9uL3dlYi9tanI0LXAyM3ItcHV3bC9zZXJ2ZXJfbGlzdF9jb21wcmVzc2Vk" // base64 of the public list URL, as Aether encodes it
	publicBootstrapSignKey = "MIICIDANBgkqhkiG9w0BAQEFAAOCAg0AMIICCAKCAgEAt7Ls+/39r+T6zNW7GiVpJfzq/xvL9SBH5rIFnk0RXYEYavax3WS6HOD35eTAqn8AniOwiH+DOkvgSKF2caqk/y1dfq47Pdymtwzp9ikpB1C5OfAysXzBiwVJlCdajBKvBZDerV1cMvRzCKvKwRmvDmHgphQQ7WfXIGbRbmmk6opMBh3roE42KcotLFtqp0RRwLtcBRNtCdsrVsjiI1Lqz/lH+T61sGjSjQ3CHMuZYSQJZo/KrvzgQXpkaCTdbObxHqb6/+i1qaVOfEsvjoiyzTxJADvSytVtcTjijhPEV6XskJVHE1Zgl+7rATr/pDQkw6DPCNBS1+Y6fy7GstZALQXwEDN/qhQI9kWkHijT8ns+i1vGg00Mk/6J75arLhqcodWsdeG/M/moWgqQAnlZAGVtJI1OgeF5fsPpXu4kctOfuZlGjVZXQNW34aOzm8r8S0eVZitPlbhcPiR4gT/aSMz/wd8lZlzZYsje/Jr8u/YtlwjjreZrGRmG8KMOzukV3lLmMppXFMvl4bxv6YFEmIuTsOhbLTwFgh7KYNjodLj/LsqRVfwz31PgWQFTEPICV7GCvgVlPRxnofqKSjgTWI4mxDhBpVcATvaoBl1L/6WLbFvBsoAUBItWwctO2xalKxF5szhGm8lccoc5MZr8kfE0uxMgsxz4er68iCID+rsCAQM="
)

// PublicBootstrapConfig is the built-in public provider value.
func PublicBootstrapConfig() AuthorizedConfig {
	raw, _ := json.Marshal(map[string]any{
		"PropagationChannelId":               publicBootstrapID,
		"SponsorId":                          publicBootstrapID,
		"RemoteServerListURLs":               []map[string]string{{"URL": publicBootstrapListURL}},
		"RemoteServerListSignaturePublicKey": publicBootstrapSignKey,
	})
	return AuthorizedConfig{Raw: raw, Source: SourcePublicBootstrap}
}

// resolveConfig returns the dedicated config when a provider supplies
// one, otherwise the public bootstrap. A provider error other than
// missing fails closed (a broken dedicated delivery must not silently
// downgrade).
func resolveConfig(provider AuthorizedProvider) (AuthorizedConfig, error) {
	if provider != nil {
		ac, err := provider()
		if err == nil {
			if ac.Source == "" {
				ac.Source = SourceDedicated
			}
			return ac, nil
		}
		var werr *Error
		if !errors.As(err, &werr) || werr.Code != ErrAuthorizedConfigMissing.Code {
			return AuthorizedConfig{}, err
		}
	}
	return PublicBootstrapConfig(), nil
}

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

func isPlaceholderID(s string) bool {
	s = strings.TrimSpace(s)
	if s == "" {
		return true
	}
	for _, r := range s {
		if r != 'F' && r != 'f' {
			return false
		}
	}
	return true
}

// SanitizeAuthorizedConfig parses raw, keeps only allowlisted fields,
// and rejects missing/placeholder identity for dedicated configs. The
// public bootstrap is accepted only when source says so AND the values
// are exactly the pinned public ones; anything else claiming to be
// public is rejected, so the placeholder path cannot be reached from
// user input.
func SanitizeAuthorizedConfig(raw []byte, source ConfigSource) ([]byte, error) {
	var obj map[string]json.RawMessage
	if err := json.Unmarshal(raw, &obj); err != nil || obj == nil {
		return nil, &Error{Code: "authorized_config_invalid", Msg: "the Psiphon configuration is not valid"}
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
			return nil, &Error{Code: "authorized_config_invalid", Msg: "the Psiphon configuration is incomplete"}
		}
		var s string
		if json.Unmarshal(v, &s) == nil {
			low := strings.ToLower(s)
			if strings.Contains(low, "placeholder") || strings.Contains(low, "example") || strings.Contains(low, "changeme") {
				return nil, &Error{Code: "authorized_config_invalid", Msg: "the Psiphon configuration is incomplete"}
			}
		}
	}
	if source == SourcePublicBootstrap {
		if !isExactPublicBootstrap(clean) {
			return nil, &Error{Code: "authorized_config_invalid", Msg: "the Psiphon configuration is not valid"}
		}
	} else {
		for _, k := range []string{"PropagationChannelId", "SponsorId"} {
			var s string
			if json.Unmarshal(clean[k], &s) != nil || isPlaceholderID(s) {
				return nil, &Error{Code: "authorized_config_invalid", Msg: "the Psiphon configuration is incomplete"}
			}
		}
	}
	return json.Marshal(clean)
}

func isExactPublicBootstrap(clean map[string]json.RawMessage) bool {
	var channel, sponsor, key string
	if json.Unmarshal(clean["PropagationChannelId"], &channel) != nil || channel != publicBootstrapID {
		return false
	}
	if json.Unmarshal(clean["SponsorId"], &sponsor) != nil || sponsor != publicBootstrapID {
		return false
	}
	if json.Unmarshal(clean["RemoteServerListSignaturePublicKey"], &key) != nil || key != publicBootstrapSignKey {
		return false
	}
	var urls []map[string]string
	if json.Unmarshal(clean["RemoteServerListURLs"], &urls) != nil || len(urls) != 1 || urls[0]["URL"] != publicBootstrapListURL {
		return false
	}
	return true
}

// writeAuthorizedFiles writes the sanitized config (and entries) into dir
// with private permissions and returns their paths. Caller removes them
// on stop. dir is created 0700.
func writeAuthorizedFiles(dir string, ac AuthorizedConfig) (configPath, entriesPath string, err error) {
	if !ac.ExpiresAt.IsZero() && time.Now().After(ac.ExpiresAt) {
		return "", "", &Error{Code: "authorized_config_expired", Msg: "the Psiphon configuration has expired"}
	}
	clean, err := SanitizeAuthorizedConfig(ac.Raw, ac.Source)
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
