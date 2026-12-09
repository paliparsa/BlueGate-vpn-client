package tunservice

import (
	"errors"
	"strings"
	"testing"
)

// resolved picks the link up late: the first applies fail, a later one
// sticks, and apply keeps trying until resolved shows the setting.
func TestLinuxDNSRetriesUntilResolvedShowsIt(t *testing.T) {
	applied := false
	failures := 2
	var calls []string
	d := linuxDNS{
		servers: []string{"198.18.0.2", "fdfe:dcba:9876::2"},
		run: func(args ...string) (string, error) {
			calls = append(calls, strings.Join(args, " "))
			switch args[0] {
			case "dns":
				if failures > 0 {
					failures--
					return "", errors.New("link not known yet")
				}
				applied = true
				return "", nil
			case "status":
				if applied {
					return "DNS Servers: 198.18.0.2 fdfe:dcba:9876::2\nDNS Domain: ~.", nil
				}
				return "Current Scopes: none", nil
			default:
				return "", nil
			}
		},
	}
	if err := d.apply(); err != nil {
		t.Fatal(err)
	}
	if !applied {
		t.Fatal("the DNS server was never applied")
	}
	joined := strings.Join(calls, "\n")
	for _, want := range []string{
		"dns bluegate-vpn 198.18.0.2 fdfe:dcba:9876::2",
		"domain bluegate-vpn ~.",
		"default-route bluegate-vpn true",
	} {
		if !strings.Contains(joined, want) {
			t.Errorf("resolvectl was not called with %q; calls:\n%s", want, joined)
		}
	}
}

// Another resolver setup (no resolvectl) is not an error.
func TestLinuxDNSWithoutResolvectlIsNotAnError(t *testing.T) {
	d := linuxDNS{
		servers: []string{"198.18.0.2"},
		run: func(args ...string) (string, error) {
			return "", errNoResolvectl
		},
	}
	if err := d.apply(); err != nil {
		t.Fatal(err)
	}
	if err := d.revert(); err != nil {
		t.Fatal(err)
	}
}

func TestLinuxDNSRevertIsIdempotentWhenAdapterIsGone(t *testing.T) {
	called := false
	d := linuxDNS{
		interfaceExists: func(name string) bool {
			if name != AdapterName {
				t.Fatalf("checked interface %q, want %q", name, AdapterName)
			}
			return false
		},
		run: func(args ...string) (string, error) {
			called = true
			return "", errors.New("resolvectl must not run")
		},
	}
	if err := d.revert(); err != nil {
		t.Fatal(err)
	}
	if called {
		t.Fatal("resolvectl ran for a missing adapter")
	}
}

func TestLinuxDNSRevertToleratesAdapterVanishing(t *testing.T) {
	d := linuxDNS{
		interfaceExists: func(string) bool { return true },
		run: func(args ...string) (string, error) {
			if got := strings.Join(args, " "); got != "revert bluegate-vpn" {
				t.Fatalf("resolvectl called with %q", got)
			}
			return "", errors.New(`resolvectl revert: Failed to resolve interface "bluegate-vpn": No such device`)
		},
	}
	if err := d.revert(); err != nil {
		t.Fatal(err)
	}
}

func TestLinuxDNSRevertRunsAndKeepsRealErrors(t *testing.T) {
	var calls []string
	d := linuxDNS{
		interfaceExists: func(string) bool { return true },
		run: func(args ...string) (string, error) {
			calls = append(calls, strings.Join(args, " "))
			return "", errors.New("resolvectl revert: permission denied")
		},
	}
	if err := d.revert(); err == nil || !strings.Contains(err.Error(), "permission denied") {
		t.Fatalf("revert error = %v, want permission denied", err)
	}
	if len(calls) != 1 || calls[0] != "revert bluegate-vpn" {
		t.Fatalf("resolvectl calls = %v", calls)
	}
}
