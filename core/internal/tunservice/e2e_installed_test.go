//go:build e2e && (linux || darwin || windows)

package tunservice

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"os"
	"os/exec"
	"runtime"
	"strings"
	"testing"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/egress"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/tunapi"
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
	// By name: the system's DNS is the TUN's FakeDNS, so the stand-in
	// sees the name. The name need not exist; the stand-in's own dial
	// fails, but it must have been asked by name.
	_ = exec.Command("curl", "-s", "-m", "15", "-o", os.DevNull, "http://"+name+"/").Run()
	if !seen.has(name + ":80") {
		t.Errorf("a connection to %s did not reach the stand-in by name; it saw %v", name, seen.list())
	}
	if code := curl("https://1.1.1.1/"); (code != "200" && code != "301") || !seen.has("1.1.1.1:443") {
		t.Errorf("https://1.1.1.1/ gave %q; the stand-in saw %v", code, seen.list())
	}
	for _, target := range []string{name + ":80", "1.1.1.1:443"} {
		if n := seen.count(target); n > 2 {
			t.Errorf("the stand-in saw %d connections to %s: its own go back into the TUN", n, target)
		}
	}
	// Adapter DNS and routes while the TUN is still up: after close
	// and uninstall they are gone, and a workflow-side dump on failure
	// would only show the machine without the TUN.
	dumpNetwork(t)
	t.Logf("egress diagnostic snapshot before close: %s", egress.DiagnosticSnapshot())
	ask(tunapi.Message{Type: tunapi.TypeClose}, tunapi.TypeClosed)
	egress.ClearTun()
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
