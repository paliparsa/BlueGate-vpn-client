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
