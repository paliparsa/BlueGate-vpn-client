package tunservice

import (
	"net/netip"
	"strings"
	"sync"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
)

// Programs that skip the VPN (tunapi.Program, the core's tun.programs): the
// service finds the program behind an app's new connection by its address
// on the adapter (findProgram: the system's table of sockets), and sends a
// chosen program's traffic directly, outside the TUN (egress), instead of to
// the core: its TCP and UDP, or its UDP alone. Other programs' UDP goes through
// the VPN on the ports Mozilla carries (udp.go) and is refused on the others; a
// refused call or game is told to the core once per program (tellRefused), so
// the app can offer to send it directly.

// programSet is the programs that skip the VPN, keyed only by canonical
// full executable path. Legacy name-only and wildcard entries are ignored:
// another program with the same file name must never inherit bypass.
type programSet struct {
	paths map[string]bool
}

func newProgramSet(programs []tunapi.Program) programSet {
	set := programSet{paths: map[string]bool{}}
	for _, p := range programs {
		if path := tunapi.CanonicalProgramPath(p.Path); path != "" {
			set.paths[path] = p.UDPOnly
		}
	}
	return set
}

func (s programSet) size() int { return len(s.paths) }

// lookup reports whether the executable at path skips the VPN, and whether
// only its UDP does.
func (s programSet) lookup(path string) (udpOnly, ok bool) {
	canonical := tunapi.CanonicalProgramPath(path)
	if canonical == "" {
		return false, false
	}
	udpOnly, ok = s.paths[canonical]
	return udpOnly, ok
}

// programName is the file name of an executable's path.
func programName(path string) string {
	if i := strings.LastIndexAny(path, `/\`); i >= 0 {
		return path[i+1:]
	}
	return path
}

// programOwner is the process behind a socket. PID alone is not identity:
// start distinguishes a reused PID, and path is the bypass identity.
type programOwner struct {
	pid   uint32
	path  string
	start string
}

// findProgram is the owner of the socket whose local address is source;
// tests replace it.
var findProgram = ownerProgram

// processIdentity revalidates a cached owner; tests replace it.
var processIdentity = tunapi.ProcessIdentity

// owners keeps the programs of UDP ports a moment: a port whose UDP is
// refused is asked about again with each packet. A cached entry is trusted
// only while the same PID still has the same start identity and executable
// path, so a reused source port/PID cannot inherit another program's bypass.
type owners struct {
	mu   sync.Mutex
	seen map[netip.AddrPort]owner
}

type owner struct {
	programOwner
	at time.Time
}

const (
	ownerTTL  = 5 * time.Second
	maxOwners = 4096
)

// udp is the program of the UDP port source.
func (o *owners) udp(source netip.AddrPort) string {
	now := time.Now()
	o.mu.Lock()
	e, ok := o.seen[source]
	o.mu.Unlock()
	if ok && now.Sub(e.at) < ownerTTL && e.pid != 0 {
		if path, start, err := processIdentity(e.pid); err == nil && start == e.start &&
			tunapi.SameProgramPath(path, e.path) {
			return e.path
		}
	}
	found := lookProgram(true, source)
	o.mu.Lock()
	if o.seen == nil || len(o.seen) >= maxOwners {
		o.seen = map[netip.AddrPort]owner{}
	}
	o.seen[source] = owner{programOwner: found, at: now}
	o.mu.Unlock()
	return found.path
}

// lookProgram is findProgram, empty when it finds none.
func lookProgram(udp bool, source netip.AddrPort) programOwner {
	found, err := findProgram(udp, source)
	if err != nil {
		logx.Debug("TUN: no program found for source=%s udp=%v err=%s", source, udp, logx.Err(err))
		return programOwner{}
	}
	return found
}

// programSet is the session's programs that skip the VPN.
func (s *session) programSet() programSet {
	if p := s.programs.Load(); p != nil {
		return *p
	}
	return programSet{}
}

// setPrograms replaces the programs that skip the VPN: for the TCP
// connections that open from now on, and every UDP flow, which is judged
// again (a program just added may call at once; one just removed stops).
func (s *session) setPrograms(programs []tunapi.Program) {
	set := newProgramSet(programs)
	s.programs.Store(&set)
	if s.dev != nil {
		s.dev.ResetFlows()
	}
	logx.Info("TUN: programs that skip the VPN count=%d", set.size())
}

// directTCP reports whether the TCP connection from source is sent
// directly: its program's whole traffic skips the VPN.
func (s *session) directTCP(source netip.AddrPort) bool {
	set := s.programSet()
	if set.size() == 0 {
		return false
	}
	path := lookProgram(false, source).path
	if udpOnly, ok := set.lookup(path); ok && !udpOnly {
		logx.Debug("TUN: program=%s connects directly", programName(path))
		return true
	}
	return false
}

// takeUDP decides on a port's first UDP packet to dst: it starts a flow when
// it goes anywhere (udpRoute).
func (s *session) takeUDP(source, dst netip.AddrPort) bool {
	return s.udpRoute(source, dst) != udpRefused
}

// callLike reports whether UDP to dst looks like a call or a game: to an
// address on the internet (a fake one stands for a name), and not QUIC
// (443), DNS (53, 853), or the clock (123).
func callLike(dst netip.AddrPort) bool {
	switch dst.Port() {
	case 53, 123, 443, 853:
		return false
	}
	addr := dst.Addr().Unmap()
	return addr.IsGlobalUnicast() && !addr.IsPrivate()
}

// tellRefused tells the core, once per program in the session, that a
// program's UDP that looks like a call or a game was refused (protocol 2),
// with the program's executable. Until the TUN is routed the core waits for
// its replies, so nothing is sent then; the next refused packet tells it.
func (s *session) tellRefused(name, path string) {
	if s.protocol < 2 || !s.live.Load() {
		return
	}
	key := tunapi.CanonicalProgramPath(path)
	if key == "" {
		key = strings.ToLower(name)
	}
	s.toldMu.Lock()
	if s.told[key] {
		s.toldMu.Unlock()
		return
	}
	if s.told == nil {
		s.told = map[string]bool{}
	}
	s.told[key] = true
	s.toldMu.Unlock()
	logx.Info("TUN: UDP of program=%s refused (Mozilla does not carry its port)", name)
	// Off the packet path: the core may be slow to read.
	go func() { _ = s.owner.Send(tunapi.Message{Type: tunapi.TypeUDPRefused, Program: name, Path: path}) }()
}
