package tunservice

import (
	"errors"
	"fmt"
	"io"
	"net"
	"os/exec"
	"strings"
	"sync"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
)

// On Linux the TUN's rules (tunstack) are the filters: every packet to port
// 53 goes into the TUN, whatever its address, but from a socket bound to
// an interface (the core's); and an adapter without IPv6 gets an
// unreachable rule for IPv6 (tunstack.Config.BlockIPv6).
//
// systemd-resolved also has to be told to ask the TUN's DNS server for
// every name. sing-tun starts that in the background and ignores its
// errors, which left resolved with no scope for the link on a busy CI
// runner: the TUN was up, but the system's DNS never gave a fake
// address. So the service applies it itself, synchronously, retries
// until resolved shows it, and re-checks while the TUN runs (a network
// manager can reset a link's settings meanwhile), like macOS.

const (
	linuxDNSRecheck = 10 * time.Second
	linuxDNSRetry   = 500 * time.Millisecond
	linuxDNSTries   = 30
)

// linuxDNS applies the TUN's DNS server to systemd-resolved's link.
type linuxDNS struct {
	// run runs resolvectl; tests replace it. A missing resolvectl is
	// reported as errNoResolvectl.
	run             func(args ...string) (string, error)
	interfaceExists func(name string) bool
	servers         []string
}

var errNoResolvectl = errors.New("resolvectl is not available")

func systemLinuxDNS(blockIPv6 bool) linuxDNS {
	servers := []string{adapterV4.Addr().Next().String()}
	if !blockIPv6 {
		servers = append(servers, adapterV6.Addr().Next().String())
	}
	return linuxDNS{
		run: func(args ...string) (string, error) {
			path, err := exec.LookPath("resolvectl")
			if err != nil {
				return "", errNoResolvectl
			}
			out, err := exec.Command(path, args...).CombinedOutput()
			text := strings.TrimSpace(string(out))
			if err != nil && text != "" {
				return text, fmt.Errorf("resolvectl %s: %s", args[0], text)
			}
			return text, err
		},
		interfaceExists: func(name string) bool {
			_, err := net.InterfaceByName(name)
			return err == nil
		},
		servers: servers,
	}
}

// applied reports whether resolved shows the TUN's DNS server and the
// catch-all domain on the link.
func (d linuxDNS) applied() bool {
	out, err := d.run("status", AdapterName)
	if err != nil {
		return false
	}
	for _, server := range d.servers {
		if !strings.Contains(out, server) {
			return false
		}
	}
	return strings.Contains(out, "~.")
}

// apply tells resolved, retrying while it has not picked the link up
// yet. No resolvectl (another resolver setup) is not an error: the
// port-53 rules still carry DNS into the TUN.
func (d linuxDNS) apply() error {
	var last error
	for try := 0; try < linuxDNSTries; try++ {
		if try > 0 {
			time.Sleep(linuxDNSRetry)
		}
		last = nil
		for _, args := range [][]string{
			append([]string{"dns", AdapterName}, d.servers...),
			{"domain", AdapterName, "~."},
			{"default-route", AdapterName, "true"},
		} {
			if _, err := d.run(args...); err != nil {
				if errors.Is(err, errNoResolvectl) {
					return nil
				}
				last = err
				break
			}
		}
		if last == nil && d.applied() {
			return nil
		}
		if last == nil {
			last = errors.New("systemd-resolved does not show the TUN's DNS server yet")
		}
	}
	return last
}

func (d linuxDNS) revert() error {
	// Closing the TUN removes its adapter before filters are restored, and
	// systemd-resolved drops the link's per-link settings with it. A missing
	// adapter is therefore already the desired cleaned-up state.
	if d.interfaceExists != nil && !d.interfaceExists(AdapterName) {
		return nil
	}
	_, err := d.run("revert", AdapterName)
	if errors.Is(err, errNoResolvectl) {
		return nil
	}
	// Cover the narrow race where the adapter disappears between the check
	// above and resolvectl running; other resolvectl failures still surface.
	if err != nil && strings.Contains(err.Error(),
		`Failed to resolve interface "`+AdapterName+`": No such device`) {
		return nil
	}
	return err
}

func startFilters(_ uint32, _ []string, blockIPv6 bool) (io.Closer, error) {
	dns := systemLinuxDNS(blockIPv6)
	if err := dns.apply(); err != nil {
		// The port-53 rules still carry DNS into the TUN; a resolved
		// that will not take the setting must not stop the TUN, but
		// it is said out loud instead of failing silently.
		logx.Warn("telling systemd-resolved the TUN's DNS server failed err=%s", logx.Err(err))
	}
	f := &linuxFilters{dns: dns, stop: make(chan struct{}), done: make(chan struct{})}
	go f.watch()
	return f, nil
}

type linuxFilters struct {
	dns  linuxDNS
	stop chan struct{}
	done chan struct{}
	once sync.Once
	err  error
}

func (f *linuxFilters) watch() {
	defer close(f.done)
	t := time.NewTicker(linuxDNSRecheck)
	defer t.Stop()
	for {
		select {
		case <-f.stop:
			return
		case <-t.C:
			if !f.dns.applied() {
				if err := f.dns.apply(); err != nil {
					logx.Warn("telling systemd-resolved the TUN's DNS server again failed err=%s", logx.Err(err))
				}
			}
		}
	}
}

func (f *linuxFilters) Close() error {
	f.once.Do(func() {
		close(f.stop)
		<-f.done
		f.err = f.dns.revert()
	})
	return f.err
}

// restoreFilters undoes what an earlier TUN left in resolved, when the
// service starts again after a crash.
func restoreFilters() error {
	return systemLinuxDNS(false).revert()
}
