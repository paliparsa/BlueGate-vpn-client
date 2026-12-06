package config

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

const testLink = "vless://11111111-2222-3333-4444-555555555555@example.com:443?security=tls#License"

func TestXrayLinkSealedAtRestAndRoundTrips(t *testing.T) {
	dir := t.TempDir()
	path := filepath.Join(dir, FileName)
	cfg := Default()
	cfg.Engine.Mode = EngineXray
	cfg.Engine.XrayLink = testLink
	if err := Save(path, cfg); err != nil {
		t.Fatal(err)
	}
	data, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(data), testLink) ||
		strings.Contains(string(data), "11111111-2222") {
		t.Fatalf("plaintext link on disk:\n%s", data)
	}
	if !strings.Contains(string(data), "xray_link_encrypted") {
		t.Fatalf("no sealed link on disk:\n%s", data)
	}
	loaded, _, err := Load(path)
	if err != nil {
		t.Fatal(err)
	}
	if loaded.Engine.XrayLink != testLink {
		t.Fatalf("round trip link = %q", loaded.Engine.XrayLink)
	}
}

func TestPlaintextXrayLinkMigratesOnLoad(t *testing.T) {
	dir := t.TempDir()
	path := filepath.Join(dir, FileName)
	plain := `{"version":2,"engine":{"mode":"xray","xray_link":"` + testLink + `"}}`
	if err := os.WriteFile(path, []byte(plain), 0o600); err != nil {
		t.Fatal(err)
	}
	loaded, _, err := Load(path)
	if err != nil {
		t.Fatal(err)
	}
	if loaded.Engine.XrayLink != testLink {
		t.Fatalf("migrated link = %q", loaded.Engine.XrayLink)
	}
	data, _ := os.ReadFile(path)
	if strings.Contains(string(data), testLink) {
		t.Fatalf("plaintext survived migration:\n%s", data)
	}
}

func TestTamperedXrayLinkDroppedNotFatal(t *testing.T) {
	dir := t.TempDir()
	path := filepath.Join(dir, FileName)
	cfg := Default()
	cfg.Engine.Mode = EngineXray
	cfg.Engine.XrayLink = testLink
	if err := Save(path, cfg); err != nil {
		t.Fatal(err)
	}
	data, _ := os.ReadFile(path)
	// Flip a character inside the sealed blob.
	text := string(data)
	i := strings.Index(text, "xray_link_encrypted")
	j := strings.Index(text[i:], ": \"") + i + 3
	repl := byte('A')
	if text[j] == 'A' {
		repl = 'B'
	}
	text = text[:j] + string(repl) + text[j+1:]
	if err := os.WriteFile(path, []byte(text), 0o600); err != nil {
		t.Fatal(err)
	}
	loaded, _, err := Load(path)
	if err != nil {
		t.Fatal(err)
	}
	if loaded.Engine.XrayLink != "" {
		t.Fatalf("tampered link kept: %q", loaded.Engine.XrayLink)
	}
}
