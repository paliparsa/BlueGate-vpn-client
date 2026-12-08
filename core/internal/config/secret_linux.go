//go:build linux

package config

import (
	"bytes"
	"context"
	"encoding/base64"
	"errors"
	"os/exec"
	"strings"
	"time"
)

// Secret Service wrapping through libsecret's secret-tool when a
// session is reachable; a system-service core usually has none, so
// the 0600 key file is the documented fallback (package 7). The key
// travels on stdin/stdout, never in argv.
func secretTool(args []string, stdin string) (string, error) {
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, "secret-tool", args...)
	if stdin != "" {
		cmd.Stdin = strings.NewReader(stdin)
	}
	var out bytes.Buffer
	cmd.Stdout = &out
	// Stderr is discarded, never logged.
	if err := cmd.Run(); err != nil {
		return "", err
	}
	return strings.TrimSpace(out.String()), nil
}

func wrapDataKey(dir string, key []byte) (string, error) {
	// One fixed account, overwritten on every wrap: a fresh random account
	// per wrap leaked an orphaned Secret Service item each time.
	const id = "xray-link-key"
	_, err := secretTool([]string{
		"store", "--label=BlueGate VPN Xray link key",
		"service", "bluegate-vpn-xray", "account", id,
	}, base64.StdEncoding.EncodeToString(key))
	if err == nil {
		return "secret-service:" + id, nil
	}
	return wrapDataKeyFile(dir, key)
}

func unwrapDataKey(dir, wrapped string) ([]byte, error) {
	if strings.HasPrefix(wrapped, "secret-service:") {
		id := strings.TrimPrefix(wrapped, "secret-service:")
		out, err := secretTool([]string{
			"lookup", "service", "bluegate-vpn-xray", "account", id,
		}, "")
		if err != nil || out == "" {
			return nil, errors.New("key not in secret service")
		}
		key, err := base64.StdEncoding.DecodeString(out)
		if err != nil || len(key) != 32 {
			return nil, errors.New("bad data key")
		}
		return key, nil
	}
	return unwrapDataKeyFile(dir, wrapped)
}
