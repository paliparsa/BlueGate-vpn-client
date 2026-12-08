package tunstack

import (
	"net/netip"
	"testing"

	"github.com/sagernet/netlink"
	"golang.org/x/sys/unix"
)

// Only rules shaped like this TUN's are stale; a user's or another
// program's rule in the same priority range is left alone.
func TestIsStaleRule(t *testing.T) {
	rule := func(mut func(*netlink.Rule)) netlink.Rule {
		r := *netlink.NewRule()
		r.Priority = ruleIndex + 2
		r.Family = unix.AF_INET
		mut(&r)
		return r
	}
	for _, c := range []struct {
		name string
		rule netlink.Rule
		want bool
	}{
		{"into our table", rule(func(r *netlink.Rule) { r.Table = routeTable }), true},
		{"into another table", rule(func(r *netlink.Rule) { r.Table = 100 }), false},
		{"dns into main", rule(func(r *netlink.Rule) {
			r.Invert, r.Table, r.SuppressPrefixlen = true, unix.RT_TABLE_MAIN, 0
			r.Dport = netlink.NewRulePortRange(53, 53)
		}), true},
		{"plain main table", rule(func(r *netlink.Rule) { r.Table = unix.RT_TABLE_MAIN }), false},
		{"adapter goto", rule(func(r *netlink.Rule) {
			r.IifName, r.Goto = "bluegate-vpn", ruleIndex+10
		}), true},
		{"other interface goto", rule(func(r *netlink.Rule) {
			r.IifName, r.Goto = "eth0", ruleIndex+10
		}), false},
		{"loopback v6 goto", rule(func(r *netlink.Rule) {
			r.Family = unix.AF_INET6
			r.IifName, r.Goto = "lo", ruleIndex+10
			r.Src = netip.PrefixFrom(netip.IPv6Unspecified(), 1)
		}), true},
		{"unreachable", rule(func(r *netlink.Rule) {
			r.Family, r.Type = unix.AF_INET6, unix.FR_ACT_UNREACHABLE
		}), true},
		{"unreachable with a selector", rule(func(r *netlink.Rule) {
			r.Type = unix.FR_ACT_UNREACHABLE
			r.Src = netip.MustParsePrefix("10.0.0.0/8")
		}), false},
		{"outside the range", rule(func(r *netlink.Rule) {
			r.Priority, r.Table = ruleIndex+50, routeTable
		}), false},
	} {
		if got := isStaleRule(c.rule); got != c.want {
			t.Errorf("%s: %v, want %v", c.name, got, c.want)
		}
	}
}
