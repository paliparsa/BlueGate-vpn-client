//go:build e2e && (linux || darwin || windows)

package tunservice

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"os"
	"os/exec"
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
	t.Logf("adapter %s, index %d", iface.Name, iface.Index)
	egress.SetTun(iface.Index, iface.LUID)
	defer egress.ClearTun()
	ask(tunapi.Message{Type: tunapi.TypeRoute}, tunapi.TypeRouted)
	time.Sleep(3 * time.Second)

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
	ask(tunapi.Message{Type: tunapi.TypeClose}, tunapi.TypeClosed)
	egress.ClearTun()
}
