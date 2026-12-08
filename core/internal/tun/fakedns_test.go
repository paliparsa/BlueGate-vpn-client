package tun

import (
	"errors"
	"fmt"
	"io"
	"net"
	"net/netip"
	"testing"
	"time"

	"golang.org/x/net/dns/dnsmessage"
)

func query(t *testing.T, name string, typ dnsmessage.Type) []byte {
	t.Helper()
	msg := dnsmessage.Message{
		Header: dnsmessage.Header{ID: 7, RecursionDesired: true},
		Questions: []dnsmessage.Question{{
			Name: dnsmessage.MustNewName(name), Type: typ, Class: dnsmessage.ClassINET,
		}},
	}
	b, err := msg.Pack()
	if err != nil {
		t.Fatal(err)
	}
	return b
}

func answers(t *testing.T, f *FakeDNS, name string, typ dnsmessage.Type) (dnsmessage.Message, []netip.Addr) {
	t.Helper()
	b, err := f.Answer(query(t, name, typ))
	if err != nil {
		t.Fatal(err)
	}
	var m dnsmessage.Message
	if err := m.Unpack(b); err != nil {
		t.Fatal(err)
	}
	var addrs []netip.Addr
	for _, a := range m.Answers {
		if r, ok := a.Body.(*dnsmessage.AResource); ok {
			addrs = append(addrs, netip.AddrFrom4(r.A))
		}
	}
	return m, addrs
}

func TestFakeDNSGivesEachNameAnAddressAndRemembersIt(t *testing.T) {
	f := wholeRange()
	m, a := answers(t, f, "Example.COM.", dnsmessage.TypeA)
	if m.Header.ID != 7 || !m.Header.Response || m.Header.RCode != dnsmessage.RCodeSuccess || len(a) != 1 {
		t.Fatalf("reply %+v %v", m.Header, a)
	}
	if !IsFake(a[0]) {
		t.Fatalf("%s is not in the fake range", a[0])
	}
	if _, again := answers(t, f, "example.com.", dnsmessage.TypeA); again[0] != a[0] {
		t.Fatalf("the same name got %s and %s", a[0], again[0])
	}
	_, other := answers(t, f, "example.org.", dnsmessage.TypeA)
	if other[0] == a[0] {
		t.Fatal("two names share an address")
	}
	target, ok := f.Target(netip.AddrPortFrom(a[0], 443))
	if !ok || target != "example.com:443" {
		t.Fatalf("target %q %v", target, ok)
	}
}

// AAAA gets a fake IPv6 address standing for the name, like A, so an
// IPv6 connection goes by name through the proxy.
func TestFakeDNSAnswersAAAAWithAFakeAddress(t *testing.T) {
	f := wholeRange()
	b, err := f.Answer(query(t, "example.com.", dnsmessage.TypeAAAA))
	if err != nil {
		t.Fatal(err)
	}
	var m dnsmessage.Message
	if err := m.Unpack(b); err != nil || len(m.Answers) != 1 {
		t.Fatalf("AAAA: %+v %v", m, err)
	}
	r, ok := m.Answers[0].Body.(*dnsmessage.AAAAResource)
	if !ok {
		t.Fatalf("AAAA body %T", m.Answers[0].Body)
	}
	addr := netip.AddrFrom16(r.AAAA)
	if !IsFake(addr) {
		t.Fatalf("%s is not in the fake IPv6 range", addr)
	}
	target, ok := f.Target(netip.AddrPortFrom(addr, 443))
	if !ok || target != "example.com:443" {
		t.Fatalf("target %q %v", target, ok)
	}
}

// Other types go to the forwarder and get its real answer; a forwarder
// failure is SERVFAIL, not an empty NODATA.
func TestFakeDNSForwardsOtherTypes(t *testing.T) {
	f := wholeRange()
	var asked []byte
	f.SetForward(func(q []byte) ([]byte, error) {
		asked = q
		var m dnsmessage.Message
		if err := m.Unpack(q); err != nil {
			return nil, err
		}
		m.Header.Response = true
		m.Answers = []dnsmessage.Resource{{
			Header: dnsmessage.ResourceHeader{
				Name: m.Questions[0].Name, Type: dnsmessage.TypeTXT,
				Class: dnsmessage.ClassINET, TTL: 60,
			},
			Body: &dnsmessage.TXTResource{TXT: []string{"hello"}},
		}}
		return m.Pack()
	})
	b, err := f.Answer(query(t, "example.com.", dnsmessage.TypeTXT))
	if err != nil {
		t.Fatal(err)
	}
	if len(asked) == 0 {
		t.Fatal("the query was not forwarded")
	}
	var m dnsmessage.Message
	if err := m.Unpack(b); err != nil || len(m.Answers) != 1 {
		t.Fatalf("TXT: %+v %v", m, err)
	}
	// A and AAAA stay local.
	asked = nil
	answers(t, f, "example.com.", dnsmessage.TypeA)
	if asked != nil {
		t.Fatal("an A query was forwarded")
	}
	f.SetForward(func([]byte) ([]byte, error) { return nil, errors.New("down") })
	b, err = f.Answer(query(t, "example.com.", dnsmessage.TypeMX))
	if err != nil {
		t.Fatal(err)
	}
	if err := m.Unpack(b); err != nil || m.Header.RCode != dnsmessage.RCodeServerFailure {
		t.Fatalf("MX failure: %+v %v", m.Header, err)
	}
}

// A forwarded reply larger than the query allows is truncated with TC;
// EDNS raises the limit and is answered.
func TestFakeDNSTruncatesToTheAllowedSize(t *testing.T) {
	f := wholeRange()
	f.SetForward(func(q []byte) ([]byte, error) {
		var m dnsmessage.Message
		if err := m.Unpack(q); err != nil {
			return nil, err
		}
		m.Header.Response = true
		for i := range 40 {
			m.Answers = append(m.Answers, dnsmessage.Resource{
				Header: dnsmessage.ResourceHeader{
					Name: m.Questions[0].Name, Type: dnsmessage.TypeTXT,
					Class: dnsmessage.ClassINET, TTL: 60,
				},
				Body: &dnsmessage.TXTResource{TXT: []string{fmt.Sprintf("record-%d-padding-padding", i)}},
			})
		}
		return m.Pack()
	})
	b, err := f.Answer(query(t, "example.com.", dnsmessage.TypeTXT))
	if err != nil {
		t.Fatal(err)
	}
	if len(b) > 512 {
		t.Fatalf("reply is %d bytes without EDNS", len(b))
	}
	var m dnsmessage.Message
	if err := m.Unpack(b); err != nil || !m.Header.Truncated {
		t.Fatalf("not truncated: %+v %v", m.Header, err)
	}
	// With EDNS allowing 4096 the whole answer fits.
	q := dnsmessage.Message{
		Header:    dnsmessage.Header{ID: 7, RecursionDesired: true},
		Questions: []dnsmessage.Question{{Name: dnsmessage.MustNewName("example.com."), Type: dnsmessage.TypeTXT, Class: dnsmessage.ClassINET}},
		Additionals: []dnsmessage.Resource{{
			Header: dnsmessage.ResourceHeader{Name: dnsmessage.MustNewName("."), Type: dnsmessage.TypeOPT, Class: 4096},
			Body:   &dnsmessage.OPTResource{},
		}},
	}
	qb, err := q.Pack()
	if err != nil {
		t.Fatal(err)
	}
	b, err = f.Answer(qb)
	if err != nil {
		t.Fatal(err)
	}
	if err := m.Unpack(b); err != nil || m.Header.Truncated || len(m.Answers) != 40 {
		t.Fatalf("EDNS reply: %d answers truncated=%v %v", len(m.Answers), m.Header.Truncated, err)
	}
}

// Remembered names expire when idle and are capped, oldest first out.
func TestFakeDNSBoundsWhatItRemembers(t *testing.T) {
	f := wholeRange()
	now := time.Now()
	f.now = func() time.Time { return now }
	_, a := answers(t, f, "old.test.", dnsmessage.TypeA)
	now = now.Add(fakeEntryIdle + time.Minute)
	for i := range maxFakeEntries {
		f.addrFor(fmt.Sprintf("n%d.test", i))
	}
	if len(f.byAddr) > maxFakeEntries {
		t.Fatalf("%d entries remembered", len(f.byAddr))
	}
	if _, ok := f.Name(a[0]); ok {
		t.Fatal("the idle entry was not expired")
	}
}

func TestFakeDNSKeepsLocalhost(t *testing.T) {
	_, a := answers(t, wholeRange(), "localhost.", dnsmessage.TypeA)
	if len(a) != 1 || a[0] != netip.MustParseAddr("127.0.0.1") {
		t.Fatalf("localhost: %v", a)
	}
}

func TestFakeDNSReusesAddressesAndForgetsOldNames(t *testing.T) {
	f := newFakeDNS(1, 4) // offsets 1 and 2
	_, a := answers(t, f, "a.test.", dnsmessage.TypeA)
	answers(t, f, "b.test.", dnsmessage.TypeA)
	_, c := answers(t, f, "c.test.", dnsmessage.TypeA)
	if c[0] != a[0] {
		t.Fatalf("the range did not wrap: %s, %s", a[0], c[0])
	}
	if name, _ := f.Name(a[0]); name != "c.test" {
		t.Fatalf("the reused address stands for %q", name)
	}
	if _, ok := f.Target(netip.AddrPortFrom(netip.MustParseAddr("198.19.255.200"), 80)); ok {
		t.Fatal("an unknown fake address must not be dialed")
	}
}

// The desktop's FakeDNS keeps the adapter's own addresses out, also when
// the range wraps, so a connection to them is refused like a forgotten
// fake address.
func TestDesktopFakeDNSKeepsTheAdapterAddressesOut(t *testing.T) {
	f := NewDesktopFakeDNS()
	_, a := answers(t, f, "first.test.", dnsmessage.TypeA)
	if a[0] != netip.MustParseAddr("198.18.0.4") {
		t.Fatalf("the first address is %s, want 198.18.0.4", a[0])
	}
	small := newFakeDNS(4, 7) // offsets 4 and 5
	small.fixed = f.fixed
	for _, name := range []string{"a.test.", "b.test.", "c.test."} {
		_, got := answers(t, small, name, dnsmessage.TypeA)
		if DesktopNet.Contains(got[0]) {
			t.Fatalf("%s got the adapter's address %s", name, got[0])
		}
	}
	for _, addr := range []string{"198.18.0.1", "198.18.0.2"} {
		if _, ok := f.Target(netip.AddrPortFrom(netip.MustParseAddr(addr), 853)); ok {
			t.Fatalf("a connection to the adapter's %s would be sent on", addr)
		}
	}
}

// Windows' network check gets Microsoft's real answer, in both families,
// and keeps no fake address.
func TestDesktopFakeDNSAnswersTheNetworkCheckForReal(t *testing.T) {
	f := NewDesktopFakeDNS()
	_, a := answers(t, f, "dns.msftncsi.com.", dnsmessage.TypeA)
	if len(a) != 1 || a[0] != netip.MustParseAddr("131.107.255.255") {
		t.Fatalf("A: %v", a)
	}
	b, err := f.Answer(query(t, "dns.msftncsi.com.", dnsmessage.TypeAAAA))
	if err != nil {
		t.Fatal(err)
	}
	var m dnsmessage.Message
	if err := m.Unpack(b); err != nil || len(m.Answers) != 1 {
		t.Fatalf("AAAA: %+v %v", m, err)
	}
	if r, ok := m.Answers[0].Body.(*dnsmessage.AAAAResource); !ok || netip.AddrFrom16(r.AAAA) != netip.MustParseAddr("fd3e:4f5a:5b81::1") {
		t.Fatalf("AAAA: %+v", m.Answers[0])
	}
	if _, a := answers(t, wholeRange(), "dns.msftncsi.com.", dnsmessage.TypeA); !IsFake(a[0]) {
		t.Fatal("the phone's FakeDNS has no fixed names")
	}
}

func TestTargetKeepsRealAddresses(t *testing.T) {
	f := wholeRange()
	for in, want := range map[string]string{
		"1.2.3.4:443":                 "1.2.3.4:443",
		"[2001:db8::1]:80":            "[2001:db8::1]:80",
		"[::ffff:149.154.167.51]:443": "149.154.167.51:443",
	} {
		got, ok := f.Target(netip.MustParseAddrPort(in))
		if !ok || got != want {
			t.Fatalf("%s: %q %v", in, got, ok)
		}
	}
}

func TestFakeDNSServesDNSOverTCP(t *testing.T) {
	f := wholeRange()
	client, server := net.Pipe()
	done := make(chan error, 1)
	go func() { done <- f.ServeStream(server); server.Close() }()
	for _, name := range []string{"one.test.", "two.test."} {
		q := query(t, name, dnsmessage.TypeA)
		frame := append([]byte{byte(len(q) >> 8), byte(len(q))}, q...)
		if _, err := client.Write(frame); err != nil {
			t.Fatal(err)
		}
		var size [2]byte
		if _, err := io.ReadFull(client, size[:]); err != nil {
			t.Fatal(err)
		}
		reply := make([]byte, int(size[0])<<8|int(size[1]))
		if _, err := io.ReadFull(client, reply); err != nil {
			t.Fatal(err)
		}
		var m dnsmessage.Message
		if err := m.Unpack(reply); err != nil || len(m.Answers) != 1 {
			t.Fatalf("%s: %+v %v", name, m, err)
		}
	}
	client.Close()
	if err := <-done; err != nil {
		t.Fatal(err)
	}
}

func TestVPNAddresses(t *testing.T) {
	if !IsVPNAddress(netip.MustParseAddr("172.19.0.2")) || IsVPNAddress(netip.MustParseAddr("172.19.0.9")) {
		t.Fatal("the VPN's own range is 172.19.0.0/30")
	}
}

func TestFilterAddresses(t *testing.T) {
	for _, a := range []string{"10.10.34.36", "10.10.34.34", "2001:4188:2:600:10:10:34:36", "::ffff:10.10.34.35"} {
		if !IsFilterAddress(netip.MustParseAddr(a)) {
			t.Errorf("%s is a filtering answer", a)
		}
	}
	for _, a := range []string{"10.10.35.1", "8.8.8.8", "2001:4188:2:600::1"} {
		if IsFilterAddress(netip.MustParseAddr(a)) {
			t.Errorf("%s is not", a)
		}
	}
}

// wholeRange hands out the whole range.
func wholeRange() *FakeDNS { return newFakeDNS(1, 1<<(32-fakeRange.Bits())) }

func TestFakeNetIsTheRange(t *testing.T) {
	network, netmask := FakeNet()
	if network != "198.18.0.0" || netmask != "255.254.0.0" {
		t.Fatalf("%s %s", network, netmask)
	}
}
