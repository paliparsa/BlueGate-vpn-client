// Package tun has what the VPN modes share: the addresses that stand for names
// (FakeDNS on the desktop; on the phone hev-socks5-tunnel hands them out from
// the same range), the addresses that lead nowhere through the VPN, and the
// way into the core's SOCKS5 proxy, through which every connection goes, so
// that routing, accounts, and Mozilla's tunnel apply as for any proxy client.
package tun

import (
	"encoding/binary"
	"errors"
	"io"
	"net"
	"net/netip"
	"strconv"
	"strings"
	"sync"
	"time"

	"golang.org/x/net/dns/dnsmessage"
)

// fakeRange holds the addresses FakeDNS hands out: 198.18.0.0/15, set
// aside for benchmarking (RFC 2544), so no real site uses it.
var fakeRange = netip.MustParsePrefix("198.18.0.0/15")

// fakeTTL is short: an address is reused once the range wraps.
const fakeTTL = 60

// fakeRange6 holds the IPv6 addresses FakeDNS hands out for AAAA: a ULA
// /64 next to the desktop adapter's own, so an IPv6 connection also goes
// by name through the proxy instead of to a real address outside it.
var fakeRange6 = netip.MustParsePrefix("fdfe:dcba:9877::/64")

// The remembered names are bounded: entries idle longer than
// fakeEntryIdle expire, and at most maxFakeEntries are kept, oldest
// first out, so a long session cannot grow the maps without limit.
const (
	maxFakeEntries = 8192
	fakeEntryIdle  = 10 * time.Minute
)

// FakeDNS answers A queries with an address from fakeRange per name and
// AAAA queries with one from fakeRange6, and remembers which name each
// address stands for. Other types (MX, TXT, SRV, HTTPS, ...) are passed
// to forward when one is set, so they get real answers through the VPN
// instead of an empty NODATA; without a forwarder they still get none.
type FakeDNS struct {
	mu      sync.Mutex
	byName  map[string]netip.Addr
	byName6 map[string]netip.Addr
	byAddr  map[netip.Addr]string
	seen    map[netip.Addr]time.Time
	now     func() time.Time
	// next is the offset of the next address to hand out in fakeRange;
	// offsets run from first to size-2, then start again at first.
	// next6 does the same in fakeRange6, from 1.
	next, first, size uint32
	next6             uint32
	// fixed names get these real addresses instead (A and AAAA).
	fixed map[string][]netip.Addr
	// forward answers a query FakeDNS cannot, through the VPN.
	forward func(query []byte) ([]byte, error)
}

// SetForward sets where queries for other record types go.
func (f *FakeDNS) SetForward(forward func(query []byte) ([]byte, error)) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.forward = forward
}

// DesktopNet holds the desktop TUN adapter's own addresses: the first four
// of fakeRange, which no app on a computer can be using either (WSL and
// Docker take their networks from 172.16.0.0/12, where the phone's are).
// NewDesktopFakeDNS never hands them out, so a connection to one is
// refused as a forgotten fake address.
var DesktopNet = netip.MustParsePrefix("198.18.0.0/30")

// NewDesktopFakeDNS is the desktop TUN mode's: the range after DesktopNet,
// and the real answer for the name of Windows' network check (NCSI), which
// compares it with Microsoft's address and would otherwise report no
// internet access.
func NewDesktopFakeDNS() *FakeDNS {
	f := newFakeDNS(4, 1<<(32-fakeRange.Bits()))
	f.fixed = map[string][]netip.Addr{
		"dns.msftncsi.com": {netip.MustParseAddr("131.107.255.255"), netip.MustParseAddr("fd3e:4f5a:5b81::1")},
	}
	return f
}

// newFakeDNS hands out offsets first to size-2 before reusing them; tests
// use a small size.
func newFakeDNS(first, size uint32) *FakeDNS {
	return &FakeDNS{
		byName:  map[string]netip.Addr{},
		byName6: map[string]netip.Addr{},
		byAddr:  map[netip.Addr]string{},
		seen:    map[netip.Addr]time.Time{},
		now:     time.Now,
		next:    first,
		first:   first,
		size:    size,
		next6:   1,
	}
}

// IsFake reports whether addr is in a range FakeDNS hands out.
func IsFake(addr netip.Addr) bool {
	addr = addr.Unmap()
	return fakeRange.Contains(addr) || fakeRange6.Contains(addr)
}

// FakeNet is that range as a network and a netmask.
func FakeNet() (network, netmask string) {
	return fakeRange.Addr().String(), net.IP(net.CIDRMask(fakeRange.Bits(), 32)).String()
}

// Name returns the name a fake address stands for.
func (f *FakeDNS) Name(addr netip.Addr) (string, bool) {
	f.mu.Lock()
	defer f.mu.Unlock()
	name, ok := f.byAddr[addr.Unmap()]
	if ok {
		f.seen[addr.Unmap()] = f.now()
	}
	return name, ok
}

// forget drops one remembered address and its name.
func (f *FakeDNS) forget(addr netip.Addr) {
	if name, ok := f.byAddr[addr]; ok {
		if f.byName[name] == addr {
			delete(f.byName, name)
		}
		if f.byName6[name] == addr {
			delete(f.byName6, name)
		}
		delete(f.byAddr, addr)
	}
	delete(f.seen, addr)
}

// makeRoom expires idle entries and, still at the cap, the oldest ones,
// so one more can be remembered. f.mu is held.
func (f *FakeDNS) makeRoom() {
	if len(f.byAddr) < maxFakeEntries {
		return
	}
	now := f.now()
	for addr, at := range f.seen {
		if now.Sub(at) > fakeEntryIdle {
			f.forget(addr)
		}
	}
	for len(f.byAddr) >= maxFakeEntries {
		var oldest netip.Addr
		var oldestAt time.Time
		for addr, at := range f.seen {
			if oldestAt.IsZero() || at.Before(oldestAt) {
				oldest, oldestAt = addr, at
			}
		}
		if !oldest.IsValid() {
			return
		}
		f.forget(oldest)
	}
}

// addrFor returns name's fake address, handing out the next one (and
// forgetting the name that had it) for a new name.
func (f *FakeDNS) addrFor(name string) netip.Addr {
	f.mu.Lock()
	defer f.mu.Unlock()
	if addr, ok := f.byName[name]; ok {
		f.seen[addr] = f.now()
		return addr
	}
	f.makeRoom()
	base := fakeRange.Addr().As4()
	n := uint32(base[0])<<24 | uint32(base[1])<<16 | uint32(base[2])<<8 | uint32(base[3])
	n += f.next
	addr := netip.AddrFrom4([4]byte{byte(n >> 24), byte(n >> 16), byte(n >> 8), byte(n)})
	f.next++
	if f.next >= f.size-1 { // not the broadcast address
		f.next = f.first
	}
	f.forget(addr)
	f.byAddr[addr] = name
	f.byName[name] = addr
	f.seen[addr] = f.now()
	return addr
}

// addrFor6 is addrFor for AAAA, in fakeRange6.
func (f *FakeDNS) addrFor6(name string) netip.Addr {
	f.mu.Lock()
	defer f.mu.Unlock()
	if addr, ok := f.byName6[name]; ok {
		f.seen[addr] = f.now()
		return addr
	}
	f.makeRoom()
	b := fakeRange6.Addr().As16()
	n := f.next6
	b[12], b[13], b[14], b[15] = byte(n>>24), byte(n>>16), byte(n>>8), byte(n)
	addr := netip.AddrFrom16(b)
	f.next6++
	if f.next6 == 0 { // wrapped the /64's host part; not the network address
		f.next6 = 1
	}
	f.forget(addr)
	f.byAddr[addr] = name
	f.byName6[name] = addr
	f.seen[addr] = f.now()
	return addr
}

// Answer builds the reply to a DNS query in wire format, for UDP: the
// reply fits the size the query's EDNS record allows (512 without one),
// truncated with TC set when it does not, so the app retries over TCP.
func (f *FakeDNS) Answer(query []byte) ([]byte, error) { return f.answer(query, false) }

func (f *FakeDNS) answer(query []byte, stream bool) ([]byte, error) {
	var p dnsmessage.Parser
	header, err := p.Start(query)
	if err != nil {
		return nil, err
	}
	if header.Response {
		return nil, errors.New("not a query")
	}
	questions, err := p.AllQuestions()
	if err != nil {
		return nil, err
	}
	limit := 512
	edns := false
	if err := p.SkipAllAnswers(); err == nil {
		if err := p.SkipAllAuthorities(); err == nil {
			if additionals, err := p.AllAdditionals(); err == nil {
				for _, a := range additionals {
					if a.Header.Type == dnsmessage.TypeOPT {
						edns = true
						if size := int(a.Header.Class); size > limit {
							limit = min(size, 4096)
						}
					}
				}
			}
		}
	}
	if stream {
		limit = 65535
	}
	reply := dnsmessage.Message{
		Header: dnsmessage.Header{
			ID:                 header.ID,
			Response:           true,
			OpCode:             header.OpCode,
			RecursionDesired:   header.RecursionDesired,
			RecursionAvailable: true,
			RCode:              dnsmessage.RCodeSuccess,
		},
		Questions: questions,
	}
	if header.OpCode != 0 {
		reply.RCode = dnsmessage.RCodeNotImplemented
		return packCapped(&reply, limit)
	}
	// A question FakeDNS cannot answer itself goes to the forwarder
	// whole, so MX/TXT/SRV/HTTPS and the rest get real answers.
	f.mu.Lock()
	forward := f.forward
	f.mu.Unlock()
	if forward != nil {
		for _, q := range questions {
			if f.needsForward(q) {
				resp, err := forward(query)
				if err != nil {
					reply.RCode = dnsmessage.RCodeServerFailure
					return packCapped(&reply, limit)
				}
				return capWire(resp, limit)
			}
		}
	}
	for _, q := range questions {
		name := strings.ToLower(strings.TrimSuffix(q.Name.String(), "."))
		if q.Class != dnsmessage.ClassINET || name == "" {
			continue
		}
		if addrs, ok := f.fixed[name]; ok {
			for _, addr := range addrs {
				if (q.Type == dnsmessage.TypeA && addr.Is4()) || (q.Type == dnsmessage.TypeAAAA && addr.Is6()) {
					reply.Answers = append(reply.Answers, addrRecord(q.Name, addr))
				}
			}
			continue
		}
		if name == "localhost" || strings.HasSuffix(name, ".localhost") {
			switch q.Type {
			case dnsmessage.TypeA:
				reply.Answers = append(reply.Answers, addrRecord(q.Name, netip.AddrFrom4([4]byte{127, 0, 0, 1})))
			case dnsmessage.TypeAAAA:
				reply.Answers = append(reply.Answers, addrRecord(q.Name, netip.IPv6Loopback()))
			}
			continue
		}
		switch q.Type {
		case dnsmessage.TypeA:
			reply.Answers = append(reply.Answers, addrRecord(q.Name, f.addrFor(name)))
		case dnsmessage.TypeAAAA:
			reply.Answers = append(reply.Answers, addrRecord(q.Name, f.addrFor6(name)))
		}
	}
	if edns {
		reply.Additionals = append(reply.Additionals, dnsmessage.Resource{
			Header: dnsmessage.ResourceHeader{
				Name:  dnsmessage.MustNewName("."),
				Type:  dnsmessage.TypeOPT,
				Class: 1232,
			},
			Body: &dnsmessage.OPTResource{},
		})
	}
	return packCapped(&reply, limit)
}

// needsForward reports whether q is for a type FakeDNS does not answer
// itself: not A or AAAA for an ordinary name.
func (f *FakeDNS) needsForward(q dnsmessage.Question) bool {
	name := strings.ToLower(strings.TrimSuffix(q.Name.String(), "."))
	if name == "" {
		return false
	}
	if _, ok := f.fixed[name]; ok && q.Class == dnsmessage.ClassINET {
		return q.Type != dnsmessage.TypeA && q.Type != dnsmessage.TypeAAAA
	}
	return q.Class != dnsmessage.ClassINET ||
		(q.Type != dnsmessage.TypeA && q.Type != dnsmessage.TypeAAAA)
}

// packCapped packs m within limit bytes, dropping records from the end
// (answers last) and setting TC when anything was dropped.
func packCapped(m *dnsmessage.Message, limit int) ([]byte, error) {
	for {
		b, err := m.Pack()
		if err != nil {
			return nil, err
		}
		if len(b) <= limit {
			return b, nil
		}
		m.Header.Truncated = true
		switch {
		case len(m.Additionals) > 0:
			m.Additionals = m.Additionals[:len(m.Additionals)-1]
		case len(m.Authorities) > 0:
			m.Authorities = m.Authorities[:len(m.Authorities)-1]
		case len(m.Answers) > 0:
			m.Answers = m.Answers[:len(m.Answers)-1]
		default:
			return b, nil
		}
	}
}

// capWire caps a forwarded reply the same way.
func capWire(resp []byte, limit int) ([]byte, error) {
	if len(resp) <= limit {
		return resp, nil
	}
	var m dnsmessage.Message
	if err := m.Unpack(resp); err != nil {
		return nil, err
	}
	return packCapped(&m, limit)
}

// addrRecord is an A record for an IPv4 address, else an AAAA record.
func addrRecord(name dnsmessage.Name, addr netip.Addr) dnsmessage.Resource {
	if addr.Is4() {
		return dnsmessage.Resource{
			Header: dnsmessage.ResourceHeader{Name: name, Type: dnsmessage.TypeA, Class: dnsmessage.ClassINET, TTL: fakeTTL},
			Body:   &dnsmessage.AResource{A: addr.As4()},
		}
	}
	return dnsmessage.Resource{
		Header: dnsmessage.ResourceHeader{Name: name, Type: dnsmessage.TypeAAAA, Class: dnsmessage.ClassINET, TTL: fakeTTL},
		Body:   &dnsmessage.AAAAResource{AAAA: addr.As16()},
	}
}

// Target is where a connection to dst goes through the proxy: the name a
// fake address stands for, or dst itself. ok is false for a fake address
// whose name is forgotten (from before a restart or reused).
func (f *FakeDNS) Target(dst netip.AddrPort) (target string, ok bool) {
	addr := dst.Addr().Unmap()
	if !IsFake(addr) {
		return netip.AddrPortFrom(addr, dst.Port()).String(), true
	}
	name, ok := f.Name(addr)
	if !ok {
		return "", false
	}
	return net.JoinHostPort(name, strconv.Itoa(int(dst.Port()))), true
}

// vpnNet holds the phone's VPN interface's own addresses (CoreService.kt): its
// DNS server is one of them. Nothing else listens there.
var vpnNet = netip.MustParsePrefix("172.19.0.0/30")

// filterNets hold the addresses Iran's filtering DNS gives for blocked
// names. An app may have cached one from before the VPN started; through
// the VPN the name resolves properly (fake address, then Mozilla), so a
// connection to one is refused at once, and the app asks again.
var filterNets = []netip.Prefix{
	netip.MustParsePrefix("10.10.34.0/24"),
	netip.MustParsePrefix("2001:4188:2:600:10:10:34:0/120"),
}

// IsFilterAddress reports whether addr is a filtering DNS's answer.
func IsFilterAddress(addr netip.Addr) bool {
	addr = addr.Unmap()
	for _, n := range filterNets {
		if n.Contains(addr) {
			return true
		}
	}
	return false
}

// IsVPNAddress reports whether addr is one of the VPN interface's own.
func IsVPNAddress(addr netip.Addr) bool { return vpnNet.Contains(addr.Unmap()) }

// ServeStream answers DNS over a stream (DNS over TCP: each message after
// its two-byte length) until the peer stops sending.
func (f *FakeDNS) ServeStream(rw io.ReadWriter) error {
	var size [2]byte
	for {
		if _, err := io.ReadFull(rw, size[:]); err != nil {
			if errors.Is(err, io.EOF) {
				return nil
			}
			return err
		}
		query := make([]byte, binary.BigEndian.Uint16(size[:]))
		if _, err := io.ReadFull(rw, query); err != nil {
			return err
		}
		reply, err := f.answer(query, true)
		if err != nil {
			return err
		}
		out := make([]byte, 2, 2+len(reply))
		binary.BigEndian.PutUint16(out, uint16(len(reply)))
		if _, err := rw.Write(append(out, reply...)); err != nil {
			return err
		}
	}
}
