package egress

import (
	"fmt"
	"net"
	"net/netip"
	"os"
	"strings"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
)

// DiagnosticsEnabled reports whether egress diagnostics were explicitly
// requested. They are off in normal use: the lines name destinations,
// DNS servers and local socket addresses, which is exactly what a CI
// failure needs and exactly what a user's log should not carry by
// default. Enabling them changes no routing decision; DialContext only
// makes one extra diagnostic lookup for a name (see there).
func DiagnosticsEnabled() bool {
	return os.Getenv("BLUEGATE_EGRESS_DIAGNOSTICS") == "1"
}

func diagf(format string, args ...any) {
	if DiagnosticsEnabled() {
		logx.Info("egress diagnostic: "+format, args...)
	}
}

// DiagnosticSnapshot is the state a TUN loop investigation needs at one
// moment: the TUN adapter, the physical default interfaces (index and,
// on Windows, LUID), and the DNS servers dnsServers would hand the
// resolver. It only reads; it changes nothing.
func DiagnosticSnapshot() string {
	st := current.Load()
	if st == nil {
		return "tun=none"
	}
	phys := func(v6 bool) string {
		index, ok := physical(v6, st)
		if !ok {
			return "none"
		}
		luid, _ := interfaceLUID(index)
		return fmt.Sprintf("index=%d luid=%d", index, luid)
	}
	servers := dnsServers(st)
	names := make([]string, len(servers))
	for i, s := range servers {
		names[i] = s.String()
	}
	return fmt.Sprintf("tun_index=%d tun_luid=%d physical4=[%s] physical6=[%s] dns_servers=[%s]",
		st.index, st.luid, phys(false), phys(true), strings.Join(names, " "))
}

// diagControl logs one Control decision: the destination, the TUN and
// physical interfaces, what bestInterface said, and whether the socket
// was bound to the physical interface or left on its best route
// (keepRoute), plus the bind/keep error if any.
func diagControl(network, address string, st *tunState, physicalIndex uint32, best uint32, bestOK bool, decision string, err error) {
	if !DiagnosticsEnabled() {
		return
	}
	physLUID, _ := interfaceLUID(physicalIndex)
	bestText := "none"
	if bestOK {
		bestLUID, _ := interfaceLUID(best)
		bestText = fmt.Sprintf("index=%d luid=%d", best, bestLUID)
	}
	logx.Info("egress diagnostic: control network=%s address=%s tun_index=%d tun_luid=%d physical_index=%d physical_luid=%d best=[%s] decision=%s err=%v",
		network, address, st.index, st.luid, physicalIndex, physLUID, bestText, decision, err)
}

func diagConn(what, target string, conn net.Conn, err error) {
	if !DiagnosticsEnabled() {
		return
	}
	local, remote := "<none>", "<none>"
	if conn != nil {
		if conn.LocalAddr() != nil {
			local = conn.LocalAddr().String()
		}
		if conn.RemoteAddr() != nil {
			remote = conn.RemoteAddr().String()
		}
	}
	logx.Info("egress diagnostic: %s target=%s local=%s remote=%s err=%v", what, target, local, remote, err)
}

func diagResolved(host string, addrs []netip.Addr, err error) {
	if !DiagnosticsEnabled() {
		return
	}
	names := make([]string, len(addrs))
	for i, a := range addrs {
		names[i] = a.String()
	}
	logx.Info("egress diagnostic: diagnostic_lookup host=%s resolved=[%s] err=%v", host, strings.Join(names, " "), err)
}
