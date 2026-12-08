package tunstack

import (
	"errors"
	"net/netip"

	"github.com/sagernet/netlink"
	tun "github.com/sagernet/sing-tun"
	"golang.org/x/sys/unix"
)

// The routing table and the rules' first priority of the TUN's routes on
// Linux: sing-tun puts the routes into a table of their own and sends the
// computer's traffic to it with policy rules (ip rule), which keep the
// local networks' routes, send DNS to any address into the TUN, and leave
// sockets bound to an interface (the core's, internal/egress) and replies
// to connections from outside (SSH to this computer) on the network they
// came from. Not sing-box's 2022 and 9000, so both can run.
const (
	routeTable = 2026
	ruleIndex  = 9100
)

func deviceName(name string) string { return name }

func platformOptions(o *tun.Options, cfg Config) {
	o.IPRoute2TableIndex = routeTable
	o.IPRoute2RuleIndex = ruleIndex
	// Without an IPv6 address on the device, an unreachable rule keeps
	// IPv6 from leaving outside it.
	o.StrictRoute = cfg.BlockIPv6
}

// CleanupStale removes the rules a TUN left when its process ended without
// closing it (the device and its routes go with the process; the rules
// stay, and with IPv6 blocked they would keep blocking it). Only rules
// shaped like the ones sing-tun makes for this TUN are removed: another
// program's or the user's rule in the same priority range stays.
func CleanupStale() error {
	rules, err := netlink.RuleList(netlink.FAMILY_ALL)
	if err != nil {
		return err
	}
	var errs []error
	for _, r := range rules {
		if !isStaleRule(r) {
			continue
		}
		// The whole rule, so a different rule at the same priority is
		// not the one deleted.
		del := r
		if err := netlink.RuleDel(&del); err != nil {
			errs = append(errs, err)
		}
	}
	return errors.Join(errs...)
}

// isStaleRule reports whether r is one of this TUN's rules: in its
// priority range and either into its table, the DNS rule into the main
// table, a goto past the range from the adapter or loopback, or the
// selectorless unreachable rule that blocks the missing family.
func isStaleRule(r netlink.Rule) bool {
	if r.Priority < ruleIndex || r.Priority > ruleIndex+10 {
		return false
	}
	switch {
	case r.Table == routeTable:
		return true
	case r.Invert && r.Table == unix.RT_TABLE_MAIN && r.SuppressPrefixlen == 0 &&
		r.Dport != nil && r.Dport.Start == 53 && r.Dport.End == 53:
		return true
	case r.Goto == ruleIndex+10 && (r.IifName == "bluegate-vpn" || r.IifName == "lo" ||
		r.Src == netip.PrefixFrom(netip.IPv6Unspecified(), 1) ||
		r.Src == netip.PrefixFrom(netip.AddrFrom16([16]byte{0: 128}), 1)):
		return true
	case r.Type == unix.FR_ACT_UNREACHABLE && !r.Src.IsValid() && !r.Dst.IsValid() &&
		r.IifName == "" && r.OifName == "" && !r.MarkSet && r.Dport == nil && r.Sport == nil:
		return true
	}
	return false
}
