//go:build e2e && (linux || darwin || windows)

package tunservice

import (
	"context"
	"crypto/rand"
	"encoding/binary"
	"encoding/hex"
	"fmt"
	"io"
	"net"
	"os"
	"os/exec"
	"runtime"
	"strings"
	"testing"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/egress"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/xrayengine"
)

// TestInstalledServiceEndToEnd runs the TUN through the real installed
// service (systemd/launchd/Windows SCM + pipe/socket), not an in-process
// server: install, hello, open the adapter, route, curl by name and by
// address through a SOCKS stand-in, close, uninstall. CI sets
// BLUEGATE_TUN_E2E_BIN to the bundled service binary and runs this as
// root/administrator on a machine whose network it may change.
func TestInstalledServiceEndToEnd(t *testing.T) {
	bin := os.Getenv("BLUEGATE_TUN_E2E_BIN")
	if bin == "" {
		t.Skip("BLUEGATE_TUN_E2E_BIN not set")
	}
	run := func(args ...string) string {
		t.Helper()
		out, err := exec.Command(bin, args...).CombinedOutput()
		if err != nil {
			t.Fatalf("%s %v: %v\n%s", bin, args, err, out)
		}
		return strings.TrimSpace(string(out))
	}
	run("install")
	defer run("uninstall")

	proxy, seen := standIn(t)
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	raw, err := tunapi.Dial(ctx)
	cancel()
	if err != nil {
		t.Fatalf("dialing the installed service: %v", err)
	}
	c := tunapi.NewConn(raw)
	defer c.Close()
	ask := func(m tunapi.Message, want string) tunapi.Message {
		t.Helper()
		_ = raw.SetDeadline(time.Now().Add(time.Minute))
		if err := c.Send(m); err != nil {
			t.Fatal(err)
		}
		for {
			reply, err := c.Receive()
			if err != nil {
				t.Fatal(err)
			}
			if reply.Type == tunapi.TypeUDPRefused {
				continue
			}
			if reply.Type != want {
				t.Fatalf("asked %s, got %+v", m.Type, reply)
			}
			return reply
		}
	}
	ask(tunapi.Hello("9.9.9"), tunapi.TypeHello)
	opened := ask(tunapi.Message{Type: tunapi.TypeOpen, Proxy: proxy, Username: "u", Password: "p"}, tunapi.TypeOpened)
	iface := opened.Interface
	t.Logf("adapter %s, index %d, luid %d", iface.Name, iface.Index, iface.LUID)
	egress.SetTun(iface.Index, iface.LUID)
	defer egress.ClearTun()
	ask(tunapi.Message{Type: tunapi.TypeRoute}, tunapi.TypeRouted)
	time.Sleep(3 * time.Second)
	// Diagnostics only (v1.65.1): the egress state the stand-in's own
	// dials will use, printed before any traffic so a loop failure
	// shows the physical/TUN interfaces and the DNS server list.
	t.Logf("egress diagnostic snapshot after route: %s", egress.DiagnosticSnapshot())

	// Real Xray under the TUN: fresh outbound dials (by name and by
	// address) must leave through the physical network, never come
	// back into the TUN to the stand-in. This is the v1.65.5 loop:
	// Xray's sockets were not bound outside the TUN.
	xrayFreshDials(t, seen)

	random := make([]byte, 4)
	_, _ = rand.Read(random)
	name := "e2e-" + hex.EncodeToString(random) + ".example.com"
	curl := func(url string) string {
		t.Helper()
		out, err := exec.Command("curl", "-sS", "-m", "20", "-o", os.DevNull, "-w", "%{http_code}", url).CombinedOutput()
		if err != nil {
			t.Fatalf("curl %s: %v\n%s", url, err, out)
		}
		return strings.TrimSpace(string(out))
	}
	// By name, but with exactly one controlled connection: ask the
	// TUN's FakeDNS for the name's fake address and dial that address
	// once, raw. Curl is not used here because on Windows it retries
	// a name that does not exist several times, and those retries are
	// indistinguishable in the stand-in's count from a real loop. The
	// name need not exist; the stand-in's own dial fails, but it must
	// have been asked by name exactly once. A second ask can only be
	// the stand-in's own dial coming back into the TUN.
	fake := fakeAddress(t, name)
	conn, err := net.DialTimeout("tcp", net.JoinHostPort(fake, "80"), 15*time.Second)
	if err == nil {
		_, _ = conn.Write([]byte("GET / HTTP/1.0\r\nHost: " + name + "\r\n\r\n"))
		_ = conn.SetReadDeadline(time.Now().Add(5 * time.Second))
		_, _ = conn.Read(make([]byte, 1))
		_ = conn.Close()
	}
	deadline := time.Now().Add(10 * time.Second)
	for seen.count(name+":80") == 0 && time.Now().Before(deadline) {
		time.Sleep(50 * time.Millisecond)
	}
	// Give a loop, if there is one, time to come back around.
	time.Sleep(time.Second)
	if n := seen.count(name + ":80"); n != 1 {
		t.Errorf("the stand-in saw %d connections to %s, want exactly 1 (more means its own go back into the TUN); it saw %v", n, name+":80", seen.list())
	}
	// Background traffic may already have asked for 1.1.1.1:443
	// before this point (macOS does), so judge curl by the delta.
	beforeCurl := seen.count("1.1.1.1:443")
	if code := curl("https://1.1.1.1/"); (code != "200" && code != "301") || seen.count("1.1.1.1:443") == beforeCurl {
		t.Errorf("https://1.1.1.1/ gave %q; the stand-in saw %v", code, seen.list())
	}
	if n := seen.count("1.1.1.1:443") - beforeCurl; n > 2 {
		t.Errorf("the stand-in saw %d new connections to 1.1.1.1:443: its own go back into the TUN", n)
	}
	// Adapter DNS and routes while the TUN is still up: after close
	// and uninstall they are gone, and a workflow-side dump on failure
	// would only show the machine without the TUN.
	dumpNetwork(t)
	t.Logf("egress diagnostic snapshot before close: %s", egress.DiagnosticSnapshot())
	ask(tunapi.Message{Type: tunapi.TypeClose}, tunapi.TypeClosed)
	egress.ClearTun()
}

// fakeAddress asks the TUN's FakeDNS (198.18.0.2) directly for name's
// IPv4 fake address, bypassing the system resolver and its retries.
func fakeAddress(t *testing.T, name string) string {
	t.Helper()
	resolver := &net.Resolver{
		PreferGo: true,
		Dial: func(ctx context.Context, network, address string) (net.Conn, error) {
			var d net.Dialer
			return d.DialContext(ctx, "udp4", "198.18.0.2:53")
		},
	}
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	ips, err := resolver.LookupIP(ctx, "ip4", name)
	if err != nil {
		t.Fatalf("asking FakeDNS for %s: %v", name, err)
	}
	for _, ip := range ips {
		if strings.HasPrefix(ip.String(), "198.18.") {
			return ip.String()
		}
	}
	t.Fatalf("FakeDNS gave %v for %s, not a fake address of the TUN's", ips, name)
	return ""
}

// dumpNetwork prints the adapters, their DNS servers and the routes,
// for the TUN loop investigation. Read-only; a missing tool is noted,
// not fatal, so the real assertions above still decide the test.
func dumpNetwork(t *testing.T) {
	t.Helper()
	var cmds [][]string
	switch runtime.GOOS {
	case "windows":
		cmds = [][]string{
			{"powershell", "-NoProfile", "-Command", "Get-NetAdapter | Format-List Name,InterfaceIndex,InterfaceGuid,Status"},
			{"powershell", "-NoProfile", "-Command", "Get-NetIPConfiguration -Detailed | Format-List InterfaceAlias,InterfaceIndex,IPv4Address,IPv6Address,IPv4DefaultGateway,IPv6DefaultGateway,DNSServer"},
			{"powershell", "-NoProfile", "-Command", "Get-NetRoute -AddressFamily IPv4 | Sort-Object RouteMetric | Format-Table -AutoSize DestinationPrefix,NextHop,InterfaceIndex,RouteMetric"},
			{"powershell", "-NoProfile", "-Command", "Get-NetRoute -AddressFamily IPv6 | Sort-Object RouteMetric | Format-Table -AutoSize DestinationPrefix,NextHop,InterfaceIndex,RouteMetric"},
		}
	case "darwin":
		cmds = [][]string{{"ifconfig"}, {"netstat", "-rn"}, {"scutil", "--dns"}}
	default:
		cmds = [][]string{{"ip", "addr"}, {"ip", "route", "show", "table", "all"}, {"resolvectl", "status"}}
	}
	for _, cmd := range cmds {
		out, err := exec.Command(cmd[0], cmd[1:]...).CombinedOutput()
		t.Logf("network diagnostic %v (err=%v):\n%s", cmd, err, out)
	}
}

// xrayFreshDials starts a real Xray (freedom outbound) and makes
// several fresh connections through its socks inbound after the TUN
// routes are up, asserting none of them re-enter the TUN.
func xrayFreshDials(t *testing.T, seen *targets) {
	t.Helper()
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	port := ln.Addr().(*net.TCPAddr).Port
	ln.Close()
	cfg := fmt.Sprintf(`{"log":{"loglevel":"warning"},"inbounds":[{"listen":"127.0.0.1","port":%d,"protocol":"socks","settings":{"udp":true}}],"outbounds":[{"protocol":"freedom","tag":"proxy"}]}`, port)
	engine := &xrayengine.Engine{}
	if err := engine.Start([]byte(cfg)); err != nil {
		t.Fatalf("starting Xray: %v", err)
	}
	defer engine.Stop()
	// Package 5: the socks inbound carries a random per-start login,
	// so an unauthenticated greeting is refused with {5, 255}.
	user, password := engine.SocksCredentials()
	if user == "" || password == "" {
		t.Fatal("no socks credentials after Start")
	}
	dial := func(host string, targetPort int) {
		t.Helper()
		c, err := net.DialTimeout("tcp", net.JoinHostPort("127.0.0.1", fmt.Sprint(port)), 10*time.Second)
		if err != nil {
			t.Fatalf("dialing Xray socks: %v", err)
		}
		defer c.Close()
		_ = c.SetDeadline(time.Now().Add(20 * time.Second))
		if _, err := c.Write([]byte{5, 2, 0, 2}); err != nil {
			t.Fatal(err)
		}
		reply := make([]byte, 2)
		if _, err := io.ReadFull(c, reply); err != nil {
			t.Fatal(err)
		}
		if reply[0] != 5 || reply[1] != 2 {
			t.Fatalf("socks greeting reply %v, want username/password auth", reply)
		}
		// RFC 1929 username/password sub-negotiation.
		auth := []byte{1, byte(len(user))}
		auth = append(auth, user...)
		auth = append(auth, byte(len(password)))
		auth = append(auth, password...)
		if _, err := c.Write(auth); err != nil {
			t.Fatal(err)
		}
		if _, err := io.ReadFull(c, reply); err != nil {
			t.Fatal(err)
		}
		if reply[0] != 1 || reply[1] != 0 {
			t.Fatalf("socks login reply %v, want success", reply)
		}
		req := []byte{5, 1, 0, 3, byte(len(host))}
		req = append(req, host...)
		var pb [2]byte
		binary.BigEndian.PutUint16(pb[:], uint16(targetPort))
		req = append(req, pb[:]...)
		if _, err := c.Write(req); err != nil {
			t.Fatal(err)
		}
		head := make([]byte, 4)
		if _, err := io.ReadFull(c, head); err != nil {
			t.Fatalf("Xray dial to %s:%d: %v", host, targetPort, err)
		}
		if head[1] != 0 {
			t.Fatalf("Xray dial to %s:%d refused with code %d", host, targetPort, head[1])
		}
	}
	// Snapshot first: background traffic on the runner (macOS
	// especially) may already have reached the stand-in for these
	// targets before Xray starts. Only an increase during this
	// phase can be Xray's own dial coming back into the TUN. The
	// by-address target is 8.8.8.8, not 1.1.1.1, because the
	// runner's own background traffic already uses 1.1.1.1:443.
	beforeName := seen.count("www.gstatic.com:443")
	beforeAddr := seen.count("8.8.8.8:443")
	for i := 0; i < 3; i++ {
		dial("www.gstatic.com", 443)
	}
	dial("8.8.8.8", 443)
	time.Sleep(time.Second)
	if n := seen.count("www.gstatic.com:443") - beforeName; n != 0 {
		t.Errorf("the stand-in saw %d new Xray connections to www.gstatic.com:443: Xray's own dials go back into the TUN; it saw %v", n, seen.list())
	}
	if n := seen.count("8.8.8.8:443") - beforeAddr; n != 0 {
		t.Errorf("the stand-in saw %d new Xray connections to 8.8.8.8:443: Xray's own dials go back into the TUN; it saw %v", n, seen.list())
	}
}
