package config

// Encryption at rest for engine.xray_link (package 7). The selected
// profile link carries credentials, so config.json stores it sealed
// with AES-256-GCM under a random data key; only the wrapped key is
// written beside the ciphertext. Wrapping is platform-backed where
// the core's own user context allows it:
//   - Windows: DPAPI (the account the core runs as).
//   - Linux: Secret Service via secret-tool when a session bus is
//     reachable, else a 0600 key file beside config.json. A core
//     running as a system service usually has no secret service, so
//     the key file is the common case there.
//   - macOS/other: a 0600 key file beside config.json. The app's
//     Keychain item belongs to the GUI user and a service-context
//     core cannot rely on it, so the core keeps its own key; the
//     app re-sends the link on connect if it is ever lost.
// Plaintext links from older versions are migrated on Load (the file
// is rewritten sealed) and never written again by Save.

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"encoding/base64"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/securefile"
)

var xrayLinkAAD = []byte("bluegate-xray-link-v1")
var policyLinksAAD = []byte("bluegate-policy-links-v1")
var chainLinksAAD = []byte("bluegate-chain-links-v1")

// sealXrayLink encrypts cfg.Engine.XrayLink in place for writing:
// plaintext cleared, ciphertext + wrapped key set.
func sealXrayLink(dir string, cfg *Config) error {
	if cfg.Engine.XrayLink == "" && len(cfg.Engine.PolicyLinks) == 0 &&
		len(cfg.Engine.ChainLinks) == 0 {
		cfg.Engine.XrayLinkEncrypted = ""
		cfg.Engine.PolicyLinksEncrypted = ""
		cfg.Engine.ChainLinksEncrypted = ""
		cfg.Engine.XrayKeyWrapped = ""
		return nil
	}
	key, wrapped, err := dataKey(dir, cfg.Engine.XrayKeyWrapped)
	if err != nil {
		return err
	}
	block, err := aes.NewCipher(key)
	if err != nil {
		return err
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return err
	}
	nonce := make([]byte, gcm.NonceSize())
	if _, err := rand.Read(nonce); err != nil {
		return err
	}
	if cfg.Engine.XrayLink != "" {
		sealed := gcm.Seal(nil, nonce, []byte(cfg.Engine.XrayLink), xrayLinkAAD)
		cfg.Engine.XrayLinkEncrypted = base64.StdEncoding.EncodeToString(
			append(nonce, sealed...))
	} else {
		cfg.Engine.XrayLinkEncrypted = ""
	}
	if len(cfg.Engine.PolicyLinks) > 0 {
		nonce2 := make([]byte, gcm.NonceSize())
		if _, err := rand.Read(nonce2); err != nil {
			return err
		}
		sealed := gcm.Seal(nil, nonce2,
			[]byte(strings.Join(cfg.Engine.PolicyLinks, "\n")), policyLinksAAD)
		cfg.Engine.PolicyLinksEncrypted = base64.StdEncoding.EncodeToString(
			append(nonce2, sealed...))
	} else {
		cfg.Engine.PolicyLinksEncrypted = ""
	}
	if len(cfg.Engine.ChainLinks) > 0 {
		nonce3 := make([]byte, gcm.NonceSize())
		if _, err := rand.Read(nonce3); err != nil {
			return err
		}
		sealed := gcm.Seal(nil, nonce3,
			[]byte(strings.Join(cfg.Engine.ChainLinks, "\n")), chainLinksAAD)
		cfg.Engine.ChainLinksEncrypted = base64.StdEncoding.EncodeToString(
			append(nonce3, sealed...))
	} else {
		cfg.Engine.ChainLinksEncrypted = ""
	}
	cfg.Engine.XrayKeyWrapped = wrapped
	cfg.Engine.XrayLink = ""
	cfg.Engine.PolicyLinks = nil
	cfg.Engine.ChainLinks = nil
	return nil
}

// openXrayLink decrypts the stored link into cfg.Engine.XrayLink.
// A plaintext link (older version) is left as-is and reported so the
// caller rewrites the file sealed.
func openXrayLink(dir string, cfg *Config) (migrate bool, err error) {
	if cfg.Engine.XrayLinkEncrypted == "" && cfg.Engine.PolicyLinksEncrypted == "" &&
		cfg.Engine.ChainLinksEncrypted == "" {
		return cfg.Engine.XrayLink != "" || len(cfg.Engine.PolicyLinks) > 0 ||
			len(cfg.Engine.ChainLinks) > 0, nil
	}
	plaintext := cfg.Engine.XrayLink != "" || len(cfg.Engine.PolicyLinks) > 0 ||
		len(cfg.Engine.ChainLinks) > 0
	key, err := unwrapDataKey(dir, cfg.Engine.XrayKeyWrapped)
	if err != nil {
		return false, errors.New("stored Xray link key is unavailable")
	}
	block, err := aes.NewCipher(key)
	if err != nil {
		return false, err
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return false, err
	}
	open := func(encoded string, aad []byte) (string, error) {
		raw, err := base64.StdEncoding.DecodeString(encoded)
		if err != nil || len(raw) < gcm.NonceSize()+gcm.Overhead() {
			return "", errors.New("stored Xray link is not readable")
		}
		plain, err := gcm.Open(nil, raw[:gcm.NonceSize()],
			raw[gcm.NonceSize():], aad)
		if err != nil {
			return "", errors.New("stored Xray link failed authentication")
		}
		return string(plain), nil
	}
	if cfg.Engine.XrayLinkEncrypted != "" {
		plain, err := open(cfg.Engine.XrayLinkEncrypted, xrayLinkAAD)
		if err != nil {
			return false, err
		}
		cfg.Engine.XrayLink = plain
	}
	if cfg.Engine.PolicyLinksEncrypted != "" {
		plain, err := open(cfg.Engine.PolicyLinksEncrypted, policyLinksAAD)
		if err != nil {
			return false, err
		}
		cfg.Engine.PolicyLinks = strings.Split(plain, "\n")
	}
	if cfg.Engine.ChainLinksEncrypted != "" {
		plain, err := open(cfg.Engine.ChainLinksEncrypted, chainLinksAAD)
		if err != nil {
			return false, err
		}
		cfg.Engine.ChainLinks = strings.Split(plain, "\n")
	}
	// Already sealed: no rewrite. Only a plaintext leftover beside
	// the sealed fields needs migration.
	return plaintext, nil
}

// dataKey returns the existing data key when wrapped still unwraps,
// else a fresh key and its wrapping.
func dataKey(dir, wrapped string) (key []byte, newWrapped string, err error) {
	if wrapped != "" {
		if key, err := unwrapDataKey(dir, wrapped); err == nil {
			return key, wrapped, nil
		}
	}
	key = make([]byte, 32)
	if _, err := rand.Read(key); err != nil {
		return nil, "", err
	}
	wrapped, err = wrapDataKey(dir, key)
	if err != nil {
		return nil, "", fmt.Errorf("wrapping the Xray link key: %w", err)
	}
	return key, wrapped, nil
}

const keyFileName = "xray-link.key"

// wrapDataKeyFile is the fallback wrapping: the key in a 0600 file
// beside config.json, named by the marker "file:v1".
func wrapDataKeyFile(dir string, key []byte) (string, error) {
	if err := securefile.EnsurePrivateDir(dir); err != nil {
		return "", err
	}
	err := securefile.WritePrivate(filepath.Join(dir, keyFileName),
		[]byte(base64.StdEncoding.EncodeToString(key)))
	if err != nil {
		return "", err
	}
	return "file:v1", nil
}

func unwrapDataKeyFile(dir, wrapped string) ([]byte, error) {
	if wrapped != "file:v1" {
		return nil, errors.New("unknown key wrapping")
	}
	data, err := os.ReadFile(filepath.Join(dir, keyFileName))
	if err != nil {
		return nil, err
	}
	key, err := base64.StdEncoding.DecodeString(strings.TrimSpace(string(data)))
	if err != nil || len(key) != 32 {
		return nil, errors.New("bad data key file")
	}
	return key, nil
}
