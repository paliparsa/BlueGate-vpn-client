package warp

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func TestRenewWarpKeySwapAndRollback(t *testing.T) {
	dir := t.TempDir()
	m := NewSessionManager(dir, nil)
	for _, name := range identityFiles {
		if err := os.WriteFile(filepath.Join(dir, name), []byte("old-"+name), 0o600); err != nil {
			t.Fatal(err)
		}
	}
	_ = os.WriteFile(filepath.Join(dir, "aether-masque-lastconn.toml"), []byte("last"), 0o600)

	// No confirmation, no renewal.
	if err := m.RenewWarpKey(context.Background(), false); err == nil {
		t.Fatal("renewal without confirmation accepted")
	}
	// Registration failure keeps the old key.
	m.registerFn = func(context.Context, string) error {
		return &Error{Code: "warp_key_register_failed", Msg: "failed"}
	}
	if err := m.RenewWarpKey(context.Background(), true); err == nil {
		t.Fatal("failed registration accepted")
	}
	data, _ := os.ReadFile(filepath.Join(dir, "aether-masque.toml"))
	if string(data) != "old-aether-masque.toml" {
		t.Fatalf("old key lost on failure: %q", data)
	}
	if m.Status().Actions.RenewWarpKey.State != "error" {
		t.Fatalf("renewal status: %+v", m.Status().Actions)
	}
	// Success swaps every identity and clears lastconn.
	m.registerFn = func(_ context.Context, tmp string) error {
		for _, name := range identityFiles {
			if err := os.WriteFile(filepath.Join(tmp, name), []byte("new-"+name), 0o600); err != nil {
				return err
			}
		}
		return nil
	}
	if err := m.RenewWarpKey(context.Background(), true); err != nil {
		t.Fatal(err)
	}
	data, _ = os.ReadFile(filepath.Join(dir, "aether-masque.toml"))
	if string(data) != "new-aether-masque.toml" {
		t.Fatalf("new key not swapped: %q", data)
	}
	if _, err := os.Stat(filepath.Join(dir, "aether-masque-lastconn.toml")); !os.IsNotExist(err) {
		t.Fatal("lastconn kept after renewal")
	}
	if m.Status().Actions.RenewWarpKey.State != "done" {
		t.Fatalf("renewal status: %+v", m.Status().Actions)
	}
	// Status never carries key material.
	if strings.Contains(m.Status().Identity, "new-") {
		t.Fatal("key material in status")
	}
}

func TestEndpointScanRankCancelApply(t *testing.T) {
	m := NewSessionManager(t.TempDir(), nil)
	m.candidatesFn = func(cfg AetherConfig, slot string, limit int) []string {
		return []string{"162.159.198.60:500", "162.159.198.2:443", "162.159.198.1:443"}
	}
	m.scanProbeFn = func(_ context.Context, cfg AetherConfig, endpoint string) (int64, error) {
		switch endpoint {
		case "162.159.198.60:500":
			return 300, nil
		case "162.159.198.2:443":
			return 100, nil
		default:
			return 900, errors.New("down")
		}
	}
	cfg := DefaultAetherConfig()
	if _, err := m.StartEndpointScan(ScanRequest{Config: cfg, Limit: 3}); err != nil {
		t.Fatal(err)
	}
	deadline := time.Now().Add(5 * time.Second)
	for m.Status().Actions.ScanEndpoints.State == "running" && time.Now().Before(deadline) {
		time.Sleep(5 * time.Millisecond)
	}
	scan := m.Status().Actions.ScanEndpoints
	if scan.State != "done" || scan.Done != 3 || len(scan.Results) != 3 ||
		scan.Results[0].Endpoint != "162.159.198.2:443" || !scan.Results[0].Success ||
		scan.Results[2].Success {
		t.Fatalf("scan: %+v", scan)
	}
	applied, err := m.ApplyScannedEndpoint(cfg, "endpoint", "162.159.198.2:443")
	if err != nil || applied.Masque.Endpoint != "162.159.198.2:443" {
		t.Fatalf("apply: %+v %v", applied.Masque, err)
	}
	if _, err := m.ApplyScannedEndpoint(cfg, "endpoint", "162.159.198.1:443"); err == nil {
		t.Fatal("failed candidate applied")
	}
	if _, err := m.ApplyScannedEndpoint(cfg, "outer", "162.159.198.2:443"); err == nil {
		t.Fatal("wrong slot applied")
	}

	// Cancellation stops a running scan and keeps partial results.
	m.scanProbeFn = func(ctx context.Context, cfg AetherConfig, endpoint string) (int64, error) {
		<-ctx.Done()
		return 0, ctx.Err()
	}
	if _, err := m.StartEndpointScan(ScanRequest{Config: cfg, Limit: 3}); err != nil {
		t.Fatal(err)
	}
	m.CancelAction()
	deadline = time.Now().Add(5 * time.Second)
	for m.Status().Actions.ScanEndpoints.State == "running" && time.Now().Before(deadline) {
		time.Sleep(5 * time.Millisecond)
	}
	if m.Status().Actions.ScanEndpoints.State != "cancelled" {
		t.Fatalf("cancel: %+v", m.Status().Actions.ScanEndpoints)
	}
}

func TestEndpointCandidatesBounded(t *testing.T) {
	cfg := DefaultAetherConfig()
	got := endpointCandidates(cfg, "endpoint", 12)
	if len(got) != 12 || got[0] != "162.159.198.60:500" {
		t.Fatalf("candidates: %v", got)
	}
	seen := map[string]bool{}
	for _, c := range got {
		if seen[c] {
			t.Fatalf("duplicate candidate %s", c)
		}
		seen[c] = true
	}
	cfg.Common.IPVersion = IPVersionIPv6
	got = endpointCandidates(cfg, "endpoint", 4)
	if len(got) == 0 || !strings.HasPrefix(got[1], "[2606:") {
		t.Fatalf("ipv6 candidates: %v", got)
	}
}
