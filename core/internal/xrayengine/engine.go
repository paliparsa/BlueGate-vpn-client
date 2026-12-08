// Package xrayengine runs the embedded Xray-core (patterniha fork, pinned
// in go.mod) in-process: on Android inside the gomobile core library,
// behind the app's VpnService/TUN. The TUN stack forwards to the socks
// inbound of the generated config (xrayprofile.BuildConfig); outbound
// sockets are protected through the platform callback (VpnService.protect
// on Android) registered with Xray's dialer controller, so they never
// loop back into the VPN. The app also excludes itself from its own VPN,
// as the Mozilla core already relies on; protect is the second lock.
package xrayengine

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"sync"
	"sync/atomic"
	"syscall"
	"time"

	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/features/stats"
	"github.com/xtls/xray-core/transport/internet"

	// Register all proxy/transport handlers and the JSON config loader.
	_ "github.com/xtls/xray-core/main/distro/all"
	_ "github.com/xtls/xray-core/main/json"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/xrayprofile"
	"golang.org/x/net/proxy"
)

// SocksPort is the loopback socks inbound the TUN stack forwards to; it
// matches xrayprofile.BuildConfig's default.
const SocksPort = 10808

// Protector marks a socket fd as outside the VPN (VpnService.protect).
// It returns false when the platform refused.
type Protector func(fd int) bool

var (
	protector   atomic.Value // Protector
	protectOnce sync.Once
	protectErr  error
)

// SetProtector installs the platform protect callback. The Xray dialer
// and listener controllers are registered once; they consult the current
// callback for every outbound (and listener) socket. A nil protector
// clears the callback (sockets then rely on the app being excluded from
// its own VPN, as today).
func SetProtector(p Protector) error {
	if p == nil {
		protector.Store(Protector(nil))
		return nil
	}
	protector.Store(p)
	protectOnce.Do(func() {
		ctl := func(network, address string, c syscall.RawConn) error {
			fn, _ := protector.Load().(Protector)
			if fn == nil {
				return nil
			}
			var ok bool
			err := c.Control(func(fd uintptr) { ok = fn(int(fd)) })
			if err != nil {
				return err
			}
			if !ok {
				return fmt.Errorf("protect refused for %s %s", network, address)
			}
			return nil
		}
		if err := internet.RegisterDialerController(ctl); err != nil {
			protectErr = err
			return
		}
		protectErr = internet.RegisterListenerController(ctl)
	})
	return protectErr
}

// Engine is one running Xray instance. The zero value is ready; Start
// replaces any instance already running.
type Engine struct {
	mu   sync.Mutex
	inst *core.Instance
}

// Start runs Xray with a generated JSON config (xrayprofile.BuildConfig).
func (e *Engine) Start(configJSON []byte) error {
	e.mu.Lock()
	defer e.mu.Unlock()
	e.stopLocked()
	inst, err := core.StartInstance("json", configJSON)
	if err != nil {
		return err
	}
	e.inst = inst
	return nil
}

// Options are the user's Xray settings (package 6): the routing mode,
// the remote DNS server ("" keeps the defaults), and the sniffing and
// mux toggles. The zero value is global routing, default DNS, sniffing
// on (Sniffing is a pointer so unset means on), mux off.
type Options struct {
	Routing          string                    `json:"routing,omitempty"`
	Rules            []xrayprofile.RoutingRule `json:"routing_rules,omitempty"`
	RemoteDNS        string                    `json:"remote_dns,omitempty"`
	DirectDNS        string                    `json:"direct_dns,omitempty"`
	BootstrapDNS     string                    `json:"bootstrap_dns,omitempty"`
	DNSHosts         map[string]string         `json:"dns_hosts,omitempty"`
	DNSQueryStrategy string                    `json:"dns_query_strategy,omitempty"`
	DNSParallel      bool                      `json:"dns_parallel,omitempty"`
	DNSServeStale    bool                      `json:"dns_serve_stale,omitempty"`
	Sniffing         *bool                     `json:"sniffing,omitempty"`
	Mux              bool                      `json:"mux,omitempty"`
	// Core settings (package 8): global fragment, finer mux and
	// sniffing, log level, routing domain strategy. Zero values
	// keep the previous behaviour.
	Fragment           bool     `json:"fragment,omitempty"`
	FragmentPackets    string   `json:"fragment_packets,omitempty"`
	FragmentLength     string   `json:"fragment_length,omitempty"`
	FragmentInterval   string   `json:"fragment_interval,omitempty"`
	FragmentMaxSplit   int      `json:"fragment_max_split,omitempty"`
	MuxConcurrency     int      `json:"mux_concurrency,omitempty"`
	MuxXudpConcurrency int      `json:"mux_xudp_concurrency,omitempty"`
	MuxXudpProxyUDP443 string   `json:"mux_xudp_proxy_udp443,omitempty"`
	SniffDestOverride  []string `json:"sniff_dest_override,omitempty"`
	SniffRouteOnly     bool     `json:"sniff_route_only,omitempty"`
	LogLevel           string   `json:"log_level,omitempty"`
	DomainStrategy     string   `json:"domain_strategy,omitempty"`
	// Policy group (package 4): member share links + strategy
	// (leastPing/leastLoad/random). 2+ links run as a balancer.
	PolicyLinks    []string `json:"policy_links,omitempty"`
	PolicyStrategy string   `json:"policy_strategy,omitempty"`
	// Proxy chain (package 7): member share links in order; 2+
	// links run chained, first in, last out.
	ChainLinks []string `json:"chain_links,omitempty"`
}

// PolicyProfiles parses the policy member links.
func (o Options) PolicyProfiles() ([]*xrayprofile.Profile, error) {
	profiles := make([]*xrayprofile.Profile, 0, len(o.PolicyLinks))
	for _, link := range o.PolicyLinks {
		profile, err := xrayprofile.ParseLink(link)
		if err != nil {
			return nil, err
		}
		profiles = append(profiles, profile)
	}
	return profiles, nil
}

// ChainProfiles parses the chain member links, in order.
func (o Options) ChainProfiles() ([]*xrayprofile.Profile, error) {
	profiles := make([]*xrayprofile.Profile, 0, len(o.ChainLinks))
	for _, link := range o.ChainLinks {
		profile, err := xrayprofile.ParseLink(link)
		if err != nil {
			return nil, err
		}
		profiles = append(profiles, profile)
	}
	return profiles, nil
}

// ConfigOptions renders the settings into builder options on socksPort.
func (o Options) ConfigOptions(socksPort int) xrayprofile.ConfigOptions {
	opts := xrayprofile.ConfigOptions{
		SocksPort:          socksPort,
		Routing:            xrayprofile.RoutingMode(o.Routing),
		Rules:              o.Rules,
		Mux:                o.Mux,
		MuxConcurrency:     o.MuxConcurrency,
		MuxXudpConcurrency: o.MuxXudpConcurrency,
		MuxXudpProxyUDP443: o.MuxXudpProxyUDP443,
		NoSniffing:         o.Sniffing != nil && !*o.Sniffing,
		SniffDestOverride:  o.SniffDestOverride,
		SniffRouteOnly:     o.SniffRouteOnly,
		Fragment:           o.Fragment,
		FragmentPackets:    o.FragmentPackets,
		FragmentLength:     o.FragmentLength,
		FragmentInterval:   o.FragmentInterval,
		FragmentMaxSplit:   o.FragmentMaxSplit,
		LogLevel:           o.LogLevel,
		DomainStrategy:     o.DomainStrategy,
	}
	if o.RemoteDNS != "" {
		opts.DNSServers = []string{o.RemoteDNS}
	}
	opts.DNSDirect = o.DirectDNS
	opts.DNSBootstrap = o.BootstrapDNS
	opts.DNSHosts = o.DNSHosts
	opts.DNSQueryStrategy = o.DNSQueryStrategy
	opts.DNSParallel = o.DNSParallel
	opts.DNSServeStale = o.DNSServeStale
	opts.PolicyStrategy = o.PolicyStrategy
	if profiles, err := o.PolicyProfiles(); err == nil {
		opts.PolicyProfiles = profiles
	}
	if profiles, err := o.ChainProfiles(); err == nil {
		opts.ChainProfiles = profiles
	}
	return opts
}

// StartLink parses a share link, builds the config (socks inbound on
// SocksPort, default options) and starts the engine.
func (e *Engine) StartLink(link string) error {
	return e.StartLinkWithOptions(link, Options{})
}

// StartLinkWithOptions is StartLink with the user's Xray settings.
// Routing rules are explicit (no geoip/geosite files), so every mode
// works in the embedded core on every platform.
func (e *Engine) StartLinkWithOptions(link string, options Options) error {
	p, err := xrayprofile.ParseLink(link)
	if err != nil {
		return err
	}
	cfg, err := xrayprofile.BuildConfig(p, options.ConfigOptions(SocksPort))
	if err != nil {
		return err
	}
	return e.Start(cfg)
}

// Stop shuts the instance down; safe when not running.
func (e *Engine) Stop() {
	e.mu.Lock()
	defer e.mu.Unlock()
	e.stopLocked()
}

func (e *Engine) stopLocked() {
	if e.inst != nil {
		_ = e.inst.Close()
		e.inst = nil
	}
}

// Running reports whether an instance is up.
func (e *Engine) Running() bool {
	e.mu.Lock()
	defer e.mu.Unlock()
	return e.inst != nil
}

// Stats returns the proxy outbound's total uplink/downlink bytes since
// start (0,0 when not running or stats are off).
func (e *Engine) Stats() (up, down int64) {
	e.mu.Lock()
	inst := e.inst
	e.mu.Unlock()
	if inst == nil {
		return 0, 0
	}
	mgr, _ := inst.GetFeature(stats.ManagerType()).(stats.Manager)
	if mgr == nil {
		return 0, 0
	}
	tags := []string{"proxy", "chain-"}
	for i := 0; i < 128; i++ {
		tags = append(tags, fmt.Sprintf("proxy-%d", i))
	}
	for _, tag := range tags {
		if c := mgr.GetCounter("outbound>>>" + tag + ">>>traffic>>>uplink"); c != nil {
			up += c.Value()
		}
		if c := mgr.GetCounter("outbound>>>" + tag + ">>>traffic>>>downlink"); c != nil {
			down += c.Value()
		}
	}
	return up, down
}

// ValidateConfig checks a generated JSON config parses and builds,
// without starting it.
func ValidateConfig(configJSON []byte) error {
	_, err := core.LoadConfig("json", bytes.NewReader(configJSON))
	return err
}

// delayTestURL is the empty-204 endpoint real-delay tests use; a var so
// tests can point it at a local server.
var delayTestURL = "https://www.gstatic.com/generate_204"

// MeasureDelay starts a throwaway instance for the link on a free loopback
// port and measures real delay through its socks inbound. Like
// PattNG/v2rayNG, a first untimed request warms the tunnel (proxy, TLS and
// DNS handshakes) and the reported number is a second request reusing
// that connection, so it reflects per-request round-trip instead of
// one-off connection setup. The whole test shares the timeout budget, so
// a broken profile fails within it instead of hanging a test-all.
func MeasureDelay(link string, timeout time.Duration) (int64, error) {
	p, err := xrayprofile.ParseLink(link)
	if err != nil {
		return -1, err
	}
	port, err := freePort()
	if err != nil {
		return -1, err
	}
	cfg, err := xrayprofile.BuildConfig(p, xrayprofile.ConfigOptions{
		SocksPort: port,
		Routing:   xrayprofile.RoutingGlobal,
		NoStats:   true,
	})
	if err != nil {
		return -1, err
	}
	inst, err := core.StartInstance("json", cfg)
	if err != nil {
		return -1, err
	}
	defer inst.Close()
	dialer, err := proxy.SOCKS5("tcp", fmt.Sprintf("127.0.0.1:%d", port), nil, proxy.Direct)
	if err != nil {
		return -1, err
	}
	transport := &http.Transport{
		DialContext:         dialer.(proxy.ContextDialer).DialContext,
		ForceAttemptHTTP2:   true,
		MaxIdleConnsPerHost: 1,
		IdleConnTimeout:     timeout,
	}
	defer transport.CloseIdleConnections()
	return measureRealDelay(&http.Client{Transport: transport}, delayTestURL, timeout)
}

// measureRealDelay warms the connection with one untimed request, then
// times a second request on the kept-alive connection. Both share one
// deadline: a profile that cannot answer the warm-up fails fast and the
// timed request never starts.
func measureRealDelay(client *http.Client, url string, timeout time.Duration) (int64, error) {
	ctx, cancel := context.WithTimeout(context.Background(), timeout)
	defer cancel()
	if err := delayProbe(ctx, client, url); err != nil {
		return -1, err
	}
	start := time.Now()
	if err := delayProbe(ctx, client, url); err != nil {
		return -1, err
	}
	return time.Since(start).Milliseconds(), nil
}

func delayProbe(ctx context.Context, client *http.Client, url string) error {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, url, nil)
	if err != nil {
		return err
	}
	resp, err := client.Do(req)
	if err != nil {
		return err
	}
	// Drain (bounded) so the connection returns to the pool and the
	// timed request reuses it instead of reconnecting.
	_, _ = io.Copy(io.Discard, io.LimitReader(resp.Body, 64<<10))
	resp.Body.Close()
	if resp.StatusCode != http.StatusNoContent && resp.StatusCode != http.StatusOK {
		return errors.New("delay test: unexpected status " + resp.Status)
	}
	return nil
}

func freePort() (int, error) {
	l, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		return 0, err
	}
	defer l.Close()
	return l.Addr().(*net.TCPAddr).Port, nil
}
