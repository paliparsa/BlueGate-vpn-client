package egress

import (
	"context"
	"crypto/rand"
	"encoding/binary"
	"errors"
	"fmt"
	"io"
	"net"
	"net/netip"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"time"

	"golang.org/x/net/dns/dnsmessage"
)

// The TUN adapter's own DNS addresses (tunservice's adapterV4/V6 +1).
// While a TUN runs the system resolver is pointed at these, so Go's
// resolver config names them as its servers: CI diagnostics showed a
// lookup failing as "lookup <name> on [fdfe:dcba:9876::2]:53: no such
// host" even though dialDNS had selected and bound a physical server.
// The core must never ask them (that is FakeDNS: the answer is a fake
// address that re-enters the TUN and loops), and must not let the
// system resolver config decide at all while a TUN runs.
var tunDNSAddrs = []netip.Addr{
	netip.MustParseAddr("198.18.0.2"),
	netip.MustParseAddr("fdfe:dcba:9876::2"),
}

func isTunDNS(a netip.Addr) bool {
	a = a.Unmap().WithZone("")
	for _, t := range tunDNSAddrs {
		if a == t {
			return true
		}
	}
	return false
}

// filterDNSServers drops the TUN's DNS, duplicates and unusable
// addresses from a platform's server list.
func filterDNSServers(servers []netip.AddrPort) []netip.AddrPort {
	seen := map[netip.AddrPort]bool{}
	out := servers[:0]
	for _, s := range servers {
		a := s.Addr().Unmap().WithZone("")
		if !a.IsValid() || a.IsUnspecified() || isTunDNS(a) {
			continue
		}
		s = netip.AddrPortFrom(a, s.Port())
		if seen[s] {
			continue
		}
		seen[s] = true
		out = append(out, s)
	}
	return out
}

// selectDNSServer is the physical server a resolver dial actually goes
// to: the requested one only if it is a physical server, never the
// TUN's DNS the system config names. Rotation spreads attempts.
func selectDNSServer(requested string, servers []netip.AddrPort) (netip.AddrPort, bool) {
	if ap, err := netip.ParseAddrPort(requested); err == nil && !isTunDNS(ap.Addr()) {
		for _, s := range servers {
			if s.Addr() == ap.Addr().Unmap().WithZone("") {
				return s, true
			}
		}
	}
	if len(servers) == 0 {
		return netip.AddrPort{}, false
	}
	return servers[int(dnsTurn.Add(1))%len(servers)], true
}

// familyNetwork pins a generic udp/tcp network to the server's family,
// so a query the system config aimed at the TUN's IPv6 DNS does not
// open an IPv6 socket to an IPv4 physical server (or the reverse).
func familyNetwork(network string, server netip.AddrPort) string {
	base := strings.TrimSuffix(strings.TrimSuffix(network, "4"), "6")
	if server.Addr().Is6() {
		return base + "6"
	}
	return base + "4"
}

// lookupPhysical resolves host by asking the physical network's DNS
// servers directly, bypassing the system resolver config (which names
// the TUN's FakeDNS while a TUN runs on every desktop platform).
func lookupPhysical(ctx context.Context, host string, servers []netip.AddrPort) ([]netip.Addr, error) {
	servers = filterDNSServers(append([]netip.AddrPort(nil), servers...))
	if len(servers) == 0 {
		return nil, &net.DNSError{Err: "no DNS servers outside the TUN adapter", Name: host, IsTemporary: true}
	}
	if addrs := hostsLookup(host); len(addrs) > 0 {
		return addrs, nil
	}
	return lookupPhysicalDepth(ctx, host, servers, 0)
}

func lookupPhysicalDepth(ctx context.Context, host string, servers []netip.AddrPort, depth int) ([]netip.Addr, error) {
	var lastErr error
	// Start at a rotating server so one dead server is not always first.
	start := int(dnsTurn.Add(1)) % len(servers)
	for i := range servers {
		server := servers[(start+i)%len(servers)]
		addrs, cname, err := queryServer(ctx, host, server)
		if len(addrs) > 0 {
			return addrs, nil
		}
		if err != nil {
			var dnsErr *net.DNSError
			if errors.As(err, &dnsErr) && dnsErr.IsNotFound {
				return nil, err
			}
			lastErr = err
			continue
		}
		if cname != "" && depth < 5 {
			return lookupPhysicalDepth(ctx, cname, servers, depth+1)
		}
		lastErr = &net.DNSError{Err: "no such host", Name: host, Server: server.String(), IsNotFound: true}
	}
	if lastErr == nil {
		lastErr = &net.DNSError{Err: "no such host", Name: host, IsNotFound: true}
	}
	return nil, lastErr
}

// queryServer asks one server for A and AAAA. A family that fails does
// not hide the other; NXDOMAIN is authoritative.
func queryServer(ctx context.Context, host string, server netip.AddrPort) ([]netip.Addr, string, error) {
	var addrs []netip.Addr
	var cname string
	var lastErr error
	for _, qtype := range []dnsmessage.Type{dnsmessage.TypeA, dnsmessage.TypeAAAA} {
		got, cn, err := queryType(ctx, host, server, qtype)
		if err != nil {
			var dnsErr *net.DNSError
			if errors.As(err, &dnsErr) && dnsErr.IsNotFound {
				return nil, "", err
			}
			lastErr = err
			continue
		}
		addrs = append(addrs, got...)
		if cn != "" {
			cname = cn
		}
	}
	if len(addrs) > 0 || cname != "" {
		return addrs, cname, nil
	}
	return nil, "", lastErr
}

func queryType(ctx context.Context, host string, server netip.AddrPort, qtype dnsmessage.Type) ([]netip.Addr, string, error) {
	name, err := dnsmessage.NewName(strings.TrimSuffix(host, ".") + ".")
	if err != nil {
		return nil, "", &net.DNSError{Err: "invalid DNS name", Name: host, IsNotFound: true}
	}
	var idb [2]byte
	_, _ = rand.Read(idb[:])
	id := binary.BigEndian.Uint16(idb[:])
	msg := dnsmessage.Message{
		Header:    dnsmessage.Header{ID: id, RecursionDesired: true},
		Questions: []dnsmessage.Question{{Name: name, Type: qtype, Class: dnsmessage.ClassINET}},
	}
	packed, err := msg.Pack()
	if err != nil {
		return nil, "", err
	}
	answer, err := exchangeDNS(ctx, server, packed, false)
	if err != nil {
		return nil, "", err
	}
	var p dnsmessage.Parser
	header, err := p.Start(answer)
	if err != nil {
		return nil, "", err
	}
	if header.Truncated {
		answer, err = exchangeDNS(ctx, server, packed, true)
		if err != nil {
			return nil, "", err
		}
		header, err = p.Start(answer)
		if err != nil {
			return nil, "", err
		}
	}
	if header.RCode == dnsmessage.RCodeNameError {
		return nil, "", &net.DNSError{Err: "no such host", Name: host, Server: server.String(), IsNotFound: true}
	}
	if header.RCode != dnsmessage.RCodeSuccess {
		return nil, "", &net.DNSError{Err: fmt.Sprintf("DNS error %s", header.RCode), Name: host, Server: server.String(), IsTemporary: true}
	}
	if err := p.SkipAllQuestions(); err != nil {
		return nil, "", err
	}
	var addrs []netip.Addr
	var cname string
	for {
		h, err := p.AnswerHeader()
		if errors.Is(err, dnsmessage.ErrSectionDone) {
			break
		}
		if err != nil {
			return nil, "", err
		}
		switch h.Type {
		case dnsmessage.TypeA:
			r, err := p.AResource()
			if err != nil {
				return nil, "", err
			}
			addrs = append(addrs, netip.AddrFrom4(r.A))
		case dnsmessage.TypeAAAA:
			r, err := p.AAAAResource()
			if err != nil {
				return nil, "", err
			}
			addrs = append(addrs, netip.AddrFrom16(r.AAAA))
		case dnsmessage.TypeCNAME:
			r, err := p.CNAMEResource()
			if err != nil {
				return nil, "", err
			}
			cname = strings.TrimSuffix(r.CNAME.String(), ".")
		default:
			if err := p.SkipAnswer(); err != nil {
				return nil, "", err
			}
		}
	}
	return addrs, cname, nil
}

var exchangeDNS = exchangeDNSReal

func exchangeDNSReal(ctx context.Context, server netip.AddrPort, packed []byte, tcp bool) ([]byte, error) {
	network := "udp"
	if tcp {
		network = "tcp"
	}
	d := net.Dialer{Control: Control, Timeout: 5 * time.Second}
	conn, err := d.DialContext(ctx, familyNetwork(network, server), server.String())
	if err != nil {
		return nil, err
	}
	defer conn.Close()
	deadline := time.Now().Add(5 * time.Second)
	if dl, ok := ctx.Deadline(); ok && dl.Before(deadline) {
		deadline = dl
	}
	_ = conn.SetDeadline(deadline)
	if tcp {
		var size [2]byte
		binary.BigEndian.PutUint16(size[:], uint16(len(packed)))
		if _, err := conn.Write(append(size[:], packed...)); err != nil {
			return nil, err
		}
		if _, err := io.ReadFull(conn, size[:]); err != nil {
			return nil, err
		}
		answer := make([]byte, binary.BigEndian.Uint16(size[:]))
		_, err := io.ReadFull(conn, answer)
		return answer, err
	}
	if _, err := conn.Write(packed); err != nil {
		return nil, err
	}
	buf := make([]byte, 4096)
	n, err := conn.Read(buf)
	if err != nil {
		return nil, err
	}
	return buf[:n], nil
}

// hostsLookup reads the hosts file, as the system resolver does, so a
// name defined there still resolves while the TUN bypass is active.
func hostsLookup(host string) []netip.Addr {
	path := "/etc/hosts"
	if runtime.GOOS == "windows" {
		root := os.Getenv("SystemRoot")
		if root == "" {
			root = `C:\Windows`
		}
		path = filepath.Join(root, "System32", "drivers", "etc", "hosts")
	}
	data, err := os.ReadFile(path)
	if err != nil {
		return nil
	}
	var addrs []netip.Addr
	for _, line := range strings.Split(string(data), "\n") {
		if i := strings.Index(line, "#"); i >= 0 {
			line = line[:i]
		}
		fields := strings.Fields(line)
		if len(fields) < 2 {
			continue
		}
		for _, name := range fields[1:] {
			if strings.EqualFold(name, host) {
				if a, err := netip.ParseAddr(fields[0]); err == nil {
					addrs = append(addrs, a.Unmap())
				}
			}
		}
	}
	return addrs
}
