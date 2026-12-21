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
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"syscall"
	"time"

	"github.com/xtls/xray-core/core"
	"github.com/xtls/xray-core/transport/internet"

	// Register all proxy/transport handlers and the JSON config loader.
	_ "github.com/xtls/xray-core/main/distro/all"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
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
		if err := internet.RegisterDialerController(ctl); err != nil && !egressDialerInstalled {
			// With the desktop egress dialer installed, registration
			// reports an error but the controller is still listed and
			// both dial paths run it.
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
	// config is the running config as started (inbound auth
	// injected); socksUser/socksPassword are that login, for the
	// TUN stack and the desktop upstream. Guarded by mu.
	config                   []byte
	socksUser, socksPassword string
	connected                atomic.Bool
	gen                      int
	// probeErr is why the connection probe gave up ("" while it runs or
	// after it succeeded); guarded by mu.
	probeErr string
}

// probeBudget bounds the connection probe: a config that never carries
// traffic fails clearly instead of "connecting" forever while the
// system proxy stays unset. Tests shorten it.
var (
	probeBudget   = 30 * time.Second
	probeInterval = 2 * time.Second
	probeAttempt  = 8 * time.Second
	// stopBudget bounds closing an Xray instance; a hung Close must not
	// wedge every later switch behind Engine.mu.
	stopBudget = 5 * time.Second
)

// Start runs Xray with a generated JSON config (xrayprofile.BuildConfig).
// The new config is loaded and built before the running instance is
// touched, so a bad profile switch does not kill a healthy connection;
// if the new instance then fails to start, the previous config is
// restarted.
func (e *Engine) Start(configJSON []byte) error {
	ensureEgressDialer()
	// A random login per start on every socks/http inbound that
	// lacks one (generated and custom configs alike), so the
	// loopback inbound is not open to any local process that
	// knows its port. Restart reuses the stored config, whose
	// injected login is kept, so consumers holding it stay valid.
	configJSON, socksUser, socksPassword := injectInboundAuth(configJSON)
	cfg, err := core.LoadConfig("json", bytes.NewReader(configJSON))
	if err != nil {
		return err
	}
	inst, err := core.New(cfg)
	if err != nil {
		return err
	}
	e.mu.Lock()
	defer e.mu.Unlock()
	prevConfig := e.config
	prevUser, prevPassword := e.socksUser, e.socksPassword
	e.stopLocked()
	if err := inst.Start(); err != nil {
		closeInstance(inst)
		if prevConfig != nil {
			if prev, perr := core.StartInstance("json", prevConfig); perr == nil {
				e.inst = prev
				e.config = prevConfig
				e.socksUser, e.socksPassword = prevUser, prevPassword
				e.gen++
				e.probeErr = ""
				e.connected.Store(false)
				go e.probeConnected(e.gen, prevConfig)
			}
		}
		return err
	}
	e.inst = inst
	e.config = append([]byte(nil), configJSON...)
	e.socksUser, e.socksPassword = socksUser, socksPassword
	e.gen++
	e.probeErr = ""
	e.connected.Store(false)
	go e.probeConnected(e.gen, e.config)
	return nil
}

// Connected reports whether a probe through the running instance has
// actually carried traffic; merely running is not connected.
func (e *Engine) Connected() bool { return e.connected.Load() && e.Running() }

// ProbeError is why the connection probe gave up, "" while it runs,
// after it succeeded, or when stopped.
func (e *Engine) ProbeError() string {
	e.mu.Lock()
	defer e.mu.Unlock()
	return e.probeErr
}

// probeConnected retries a real request through the socks inbound
// until it succeeds, this generation is replaced/stopped, or the
// probe budget runs out; then ProbeError says so instead of leaving
// the UI "connecting" (and the system proxy unset) forever.
func (e *Engine) probeConnected(gen int, configJSON []byte) {
	port, user, password := socksEndpointOf(configJSON)
	if port <= 0 {
		return
	}
	deadline := time.Now().Add(probeBudget)
	var lastErr error
	for {
		e.mu.Lock()
		current := e.gen == gen && e.inst != nil
		e.mu.Unlock()
		if !current {
			return
		}
		remaining := time.Until(deadline)
		if remaining <= 0 {
			break
		}
		attempt := probeAttempt
		if remaining < attempt {
			attempt = remaining
		}
		if lastErr = probeSocks(port, user, password, attempt); lastErr == nil {
			e.mu.Lock()
			if e.gen == gen && e.inst != nil {
				e.connected.Store(true)
				e.probeErr = ""
			}
			e.mu.Unlock()
			return
		}
		if wait := time.Until(deadline); wait > 0 {
			time.Sleep(min(probeInterval, wait))
		}
	}
	e.mu.Lock()
	if e.gen == gen && e.inst != nil && !e.connected.Load() {
		e.probeErr = fmt.Sprintf("the selected config did not carry traffic within %s", probeBudget.Round(time.Second))
		if lastErr != nil {
			logx.Warn("xray connection probe failed budget=%s err=%s", probeBudget, logx.Err(lastErr))
		}
	}
	e.mu.Unlock()
}

func probeSocks(port int, user, password string, timeout time.Duration) error {
	var auth *proxy.Auth
	if user != "" {
		auth = &proxy.Auth{User: user, Password: password}
	}
	dialer, err := proxy.SOCKS5("tcp", fmt.Sprintf("127.0.0.1:%d", port), auth, proxy.Direct)
	if err != nil {
		return err
	}
	transport := &http.Transport{DialContext: dialer.(proxy.ContextDialer).DialContext}
	defer transport.CloseIdleConnections()
	ctx, cancel := context.WithTimeout(context.Background(), timeout)
	defer cancel()
	return delayProbe(ctx, &http.Client{Transport: transport, Timeout: timeout}, delayTestURL)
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
// An invalid policy/chain member is an error: silently dropping the
// group would send traffic through a single outbound the user did
// not choose.
func (o Options) ConfigOptions(socksPort int) (xrayprofile.ConfigOptions, error) {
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
	if len(o.PolicyLinks) == 1 {
		return opts, fmt.Errorf("policy group needs at least two profiles")
	}
	if len(o.ChainLinks) == 1 {
		return opts, fmt.Errorf("proxy chain needs at least two profiles")
	}
	profiles, err := o.PolicyProfiles()
	if err != nil {
		return opts, fmt.Errorf("policy group: %w", err)
	}
	opts.PolicyProfiles = profiles
	profiles, err = o.ChainProfiles()
	if err != nil {
		return opts, fmt.Errorf("proxy chain: %w", err)
	}
	opts.ChainProfiles = profiles
	return opts, nil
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
	configOptions, err := options.ConfigOptions(SocksPort)
	if err != nil {
		return err
	}
	cfg, err := xrayprofile.BuildConfig(p, configOptions)
	if err != nil {
		return err
	}
	return e.Start(cfg)
}

// Restart replaces the running instance with a fresh one on the
// same config, dropping pooled connections (the TUN starting, or a
// network change: connections opened before it are not bound outside
// the TUN / belong to the old network). No-op when not running.
func (e *Engine) Restart() error {
	e.mu.Lock()
	cfg := e.config
	e.mu.Unlock()
	if cfg == nil {
		return nil
	}
	return e.Start(cfg)
}

// SocksCredentials is the running instance's socks inbound login
// (injected at Start, or the custom config's own); "","" while
// stopped or when the config has no socks/http inbound. The TUN
// stack and the desktop upstream dial with it.
func (e *Engine) SocksCredentials() (user, password string) {
	e.mu.Lock()
	defer e.mu.Unlock()
	if e.inst == nil {
		return "", ""
	}
	return e.socksUser, e.socksPassword
}

// Stop shuts the instance down; safe when not running.
func (e *Engine) Stop() {
	e.mu.Lock()
	defer e.mu.Unlock()
	e.stopLocked()
	e.config = nil
	e.socksUser, e.socksPassword = "", ""
	e.gen++
}

func (e *Engine) stopLocked() {
	if e.inst != nil {
		closeInstance(e.inst)
		e.inst = nil
	}
	e.connected.Store(false)
	e.probeErr = ""
}

// closeInstance closes inst bounded by stopBudget: a hung Close is
// logged and abandoned so a switch or stop cannot wedge forever.
func closeInstance(inst *core.Instance) {
	done := make(chan error, 1)
	go func() { done <- inst.Close() }()
	select {
	case err := <-done:
		if err != nil {
			logx.Warn("closing the Xray engine failed err=%s", logx.Err(err))
		}
	case <-time.After(stopBudget):
		logx.Warn("closing the Xray engine timed out budget=%s; continuing without it", stopBudget)
	}
}

// Running reports whether an instance is up.
func (e *Engine) Running() bool {
	e.mu.Lock()
	defer e.mu.Unlock()
	return e.inst != nil
}

func statsTags() []string {
	tags := []string{"proxy"}
	for i := 0; i < 128; i++ {
		tags = append(tags,
			fmt.Sprintf("proxy-%d", i),
			fmt.Sprintf("chain-%d", i))
	}
	return tags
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
	mgr := inst.Stats
	if mgr == nil {
		return 0, 0
	}
	tags := statsTags()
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
// port and measures real delay through its socks inbound, the way
// PattNG/PattN do: a 1s TCP reachability pre-check of the server (skipped
// for WireGuard, custom and h3-ALPN profiles, as in PattNG), then two
// timed requests to the 204 endpoint on one kept-alive connection,
// reporting the smaller. timeout bounds each request on its own (PattNG
// uses 12s), never both together, and the profile fails only when both
// requests fail — a slow cold handshake no longer paints a working
// server red.
func MeasureDelay(link string, timeout time.Duration) (int64, error) {
	p, err := xrayprofile.ParseLink(link)
	if err != nil {
		return -1, err
	}
	if err := tcpPrecheck(p); err != nil {
		return -1, err
	}
	inst, port, user, password, err := startThrowaway(p)
	if err != nil {
		return -1, err
	}
	defer inst.Close()
	var auth *proxy.Auth
	if user != "" {
		auth = &proxy.Auth{User: user, Password: password}
	}
	dialer, err := proxy.SOCKS5("tcp", fmt.Sprintf("127.0.0.1:%d", port), auth, proxy.Direct)
	if err != nil {
		return -1, err
	}
	transport := &http.Transport{
		DialContext: dialer.(proxy.ContextDialer).DialContext,
		// PattNG's native measure: 6s TLS handshake budget, keep-alives
		// on, no forced HTTP/2.
		TLSHandshakeTimeout: 6 * time.Second,
		DisableKeepAlives:   false,
		MaxIdleConnsPerHost: 1,
	}
	defer transport.CloseIdleConnections()
	return measureRealDelay(&http.Client{Transport: transport, Timeout: timeout}, delayTestURL, timeout)
}

// startThrowaway starts a throwaway instance on a free loopback port,
// retrying with a fresh port when the chosen one is taken between
// probing and binding (TOCTOU).
func startThrowaway(p *xrayprofile.Profile) (*core.Instance, int, string, string, error) {
	ensureEgressDialer()
	var lastErr error
	for attempt := 0; attempt < 5; attempt++ {
		port, err := freePort()
		if err != nil {
			return nil, 0, "", "", err
		}
		cfg, err := xrayprofile.BuildConfig(p, xrayprofile.ConfigOptions{
			SocksPort: port,
			Routing:   xrayprofile.RoutingGlobal,
			NoStats:   true,
		})
		if err != nil {
			return nil, 0, "", "", err
		}
		// Even a throwaway delay-test inbound gets a login: it
		// lives for seconds on a guessable-free port, but no
		// loopback listener of ours is left open.
		cfg, user, password := injectInboundAuth(cfg)
		inst, err := core.StartInstance("json", cfg)
		if err == nil {
			return inst, port, user, password, nil
		}
		lastErr = err
		if !strings.Contains(err.Error(), "address already in use") {
			return nil, 0, "", "", err
		}
	}
	return nil, 0, "", "", lastErr
}

// tcpPrecheck is PattNG's reachability gate before the real-delay test:
// one direct TCP connect to the server with a 1s budget. WireGuard,
// custom and h3-ALPN profiles skip it (no plain TCP endpoint to probe),
// as do profiles without a server address or port.
func tcpPrecheck(p *xrayprofile.Profile) error {
	if p.Protocol == xrayprofile.ProtocolWireGuard || p.Protocol == xrayprofile.ProtocolCustom {
		return nil
	}
	for _, alpn := range p.ALPN {
		if strings.HasPrefix(alpn, "h3") {
			return nil
		}
	}
	// UDP transports have no TCP endpoint to probe; a TCP connect
	// would fail a healthy profile.
	switch strings.ToLower(p.Transport) {
	case "kcp", "quic":
		return nil
	}
	if p.Address == "" || p.Port <= 0 {
		return nil
	}
	// A hostname would be resolved by the system resolver, leaking
	// the server name to local DNS; only IP literals are prechecked.
	if net.ParseIP(p.Address) == nil {
		return nil
	}
	conn, err := net.DialTimeout("tcp", net.JoinHostPort(p.Address, strconv.Itoa(p.Port)), time.Second)
	if err != nil {
		return err
	}
	return conn.Close()
}

// measureRealDelay times two requests on the kept-alive connection and
// reports the smaller, like PattNG/PattN: the first absorbs the cold
// handshakes, the second rides the warm connection. Each request gets
// the full timeout on its own; the test fails only when both fail.
func measureRealDelay(client *http.Client, url string, timeout time.Duration) (int64, error) {
	var best int64 = -1
	var lastErr error
	for attempt := 0; attempt < 2; attempt++ {
		ctx, cancel := context.WithTimeout(context.Background(), timeout)
		start := time.Now()
		err := delayProbe(ctx, client, url)
		cancel()
		if err != nil {
			lastErr = err
			continue
		}
		if ms := time.Since(start).Milliseconds(); best < 0 || ms < best {
			best = ms
		}
	}
	if best < 0 {
		return -1, lastErr
	}
	return best, nil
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
