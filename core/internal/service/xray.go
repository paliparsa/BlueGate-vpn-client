package service

// The desktop Xray engine (engine.mode "xray"): Xray-core runs in-process
// inside this service (internal/xrayengine, the same embedded engine as
// Android; no separate binary). The running proxyEngine's routed opener
// dials through Xray's loopback socks inbound instead of Mozilla, so the
// local SOCKS5/HTTP listener, the TUN listener, the system proxy, the
// routing rules, and the DNS answering all work as they do for Mozilla.
// Names clients send are resolved by Xray/the profile's server (the socks
// dial carries the name), and DNS on port 53 is answered with DNS over
// HTTPS through the tunnel (proxy.RoutedOpener), so nothing resolves
// locally. A profile that does not connect fails its tunnels; nothing
// falls back to a direct connection.

import (
	"context"
	"crypto/sha256"
	"encoding/binary"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"net"
	"net/http"
	"reflect"
	"runtime"
	"strconv"
	"strings"
	"time"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/config"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/proxy"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/xrayengine"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/xrayprofile"
	socksproxy "golang.org/x/net/proxy"
)

// xrayMode reports whether cfg selects the Xray engine on this platform.
// On Android the app drives Xray through the VpnService (core/mobile), so
// the daemon there stays on Mozilla whatever the config says.
func xrayMode(cfg config.Config) bool {
	return cfg.Engine.Mode == config.EngineXray && runtime.GOOS != "android"
}

// XrayView is the Xray engine's state in GET /api/status and the answer of
// the /api/engine endpoints. It never carries the profile link (it holds
// credentials); the profile is named by its remark, protocol, and server.
type XrayView struct {
	Mode     string `json:"mode"`
	Running  bool   `json:"running"`
	Profile  string `json:"profile,omitempty"`
	Protocol string `json:"protocol,omitempty"`
	Server   string `json:"server,omitempty"`
	Up       int64  `json:"up_bytes"`
	Down     int64  `json:"down_bytes"`
	// Desired vs applied engine identity: the generation/identity the
	// user last asked for, and the pair the running engine was
	// started with. Identity is a hash of the engine config (mode,
	// link, options, group/chain members), never the link itself.
	// Applied matches desired only when the running engine really is
	// the selected config.
	DesiredGeneration uint64 `json:"desired_generation,omitempty"`
	AppliedGeneration uint64 `json:"applied_generation,omitempty"`
	DesiredIdentity   string `json:"desired_identity,omitempty"`
	AppliedIdentity   string `json:"applied_identity,omitempty"`
	ProbeOK           bool   `json:"probe_ok,omitempty"`
	// ProbeError is set when the probe budget ran out without traffic.
	ProbeError string    `json:"probe_error,omitempty"`
	StartedAt  time.Time `json:"started_at,omitzero"`
	// The Xray settings in force (package 6).
	Routing            string                    `json:"routing"`
	Rules              []xrayprofile.RoutingRule `json:"routing_rules,omitempty"`
	RemoteDNS          string                    `json:"remote_dns,omitempty"`
	DirectDNS          string                    `json:"direct_dns,omitempty"`
	BootstrapDNS       string                    `json:"bootstrap_dns,omitempty"`
	DNSHosts           map[string]string         `json:"dns_hosts,omitempty"`
	DNSQueryStrategy   string                    `json:"dns_query_strategy,omitempty"`
	DNSParallel        bool                      `json:"dns_parallel,omitempty"`
	DNSServeStale      bool                      `json:"dns_serve_stale,omitempty"`
	Sniffing           bool                      `json:"sniffing"`
	Mux                bool                      `json:"mux"`
	Fragment           bool                      `json:"fragment,omitempty"`
	FragmentPackets    string                    `json:"fragment_packets,omitempty"`
	FragmentLength     string                    `json:"fragment_length,omitempty"`
	FragmentInterval   string                    `json:"fragment_interval,omitempty"`
	FragmentMaxSplit   int                       `json:"fragment_max_split,omitempty"`
	MuxConcurrency     int                       `json:"mux_concurrency,omitempty"`
	MuxXudpConcurrency int                       `json:"mux_xudp_concurrency,omitempty"`
	MuxXudpProxyUDP443 string                    `json:"mux_xudp_proxy_udp443,omitempty"`
	SniffDestOverride  []string                  `json:"sniff_dest_override,omitempty"`
	SniffRouteOnly     bool                      `json:"sniff_route_only,omitempty"`
	LogLevel           string                    `json:"log_level,omitempty"`
	DomainStrategy     string                    `json:"domain_strategy,omitempty"`
	// Policy group in force; member links never leave the core.
	PolicyStrategy string `json:"policy_strategy,omitempty"`
	PolicyCount    int    `json:"policy_count,omitempty"`
	// Proxy chain in force; member links never leave the core.
	ChainCount int `json:"chain_count,omitempty"`
}

// EngineOptions are the Xray settings a POST /api/engine may carry;
// nil fields keep the stored values.
type EngineOptions struct {
	Routing            *string
	Rules              *[]xrayprofile.RoutingRule
	RemoteDNS          *string
	DirectDNS          *string
	BootstrapDNS       *string
	DNSHosts           *map[string]string
	DNSQueryStrategy   *string
	DNSParallel        *bool
	DNSServeStale      *bool
	Sniffing           *bool
	Mux                *bool
	Fragment           *bool
	FragmentPackets    *string
	FragmentLength     *string
	FragmentInterval   *string
	FragmentMaxSplit   *int
	MuxConcurrency     *int
	MuxXudpConcurrency *int
	MuxXudpProxyUDP443 *string
	SniffDestOverride  *[]string
	SniffRouteOnly     *bool
	LogLevel           *string
	DomainStrategy     *string
	PolicyLinks        *[]string
	PolicyStrategy     *string
	ChainLinks         *[]string
}

// engineIdentity hashes the engine config that decides what runs:
// mode, profile link, every Xray option, and policy/chain members.
// The sealed-at-rest copies are excluded (they change on every save
// without changing what runs), and defaults are normalized so the
// same effective config hashes the same.
func engineIdentity(engine config.Engine) string {
	engine.XrayLinkEncrypted = ""
	engine.XrayKeyWrapped = ""
	engine.PolicyLinksEncrypted = ""
	engine.ChainLinksEncrypted = ""
	if engine.Mode == "" {
		engine.Mode = config.EngineMozilla
	}
	if engine.Routing == "" {
		engine.Routing = config.RoutingGlobal
	}
	data, err := json.Marshal(engine)
	if err != nil {
		return ""
	}
	sum := sha256.Sum256(data)
	return hex.EncodeToString(sum[:])
}

// engineApplied reports whether engine is the desired config: same
// identity, and started for the current generation or a later one
// (a power-on after SetEngine bumps the generation once more).
func (d *Daemon) engineApplied(engine *proxyEngine) bool {
	if engine == nil || engine.identity == "" {
		return false
	}
	d.mu.Lock()
	defer d.mu.Unlock()
	desired := d.engineIdentity
	if desired == "" {
		desired = engineIdentity(d.cfg.Engine)
	}
	return engine.identity == desired && engine.generation >= d.engineGeneration
}

// xrayViewLocked is the status view's Xray section; d.mu is held, engine
// is d.engine.
func (d *Daemon) xrayViewLocked(engine *proxyEngine) XrayView {
	return xrayView(d.cfg, d.engineGeneration, d.engineIdentity, engine)
}

// xrayView builds the engine section from a config snapshot, so
// StatusView can call it after releasing d.mu (the Xray engine's
// Connected/Stats reads are external calls).
func xrayView(cfg config.Config, generation uint64, identity string, engine *proxyEngine) XrayView {
	view := XrayView{
		Mode:               cfg.Engine.Mode,
		Routing:            cfg.Engine.Routing,
		Rules:              cfg.Engine.Rules,
		RemoteDNS:          cfg.Engine.RemoteDNS,
		DirectDNS:          cfg.Engine.DirectDNS,
		BootstrapDNS:       cfg.Engine.BootstrapDNS,
		DNSHosts:           cfg.Engine.DNSHosts,
		DNSQueryStrategy:   cfg.Engine.DNSQueryStrategy,
		DNSParallel:        cfg.Engine.DNSParallel,
		DNSServeStale:      cfg.Engine.DNSServeStale,
		Sniffing:           !cfg.Engine.NoSniffing,
		Mux:                cfg.Engine.Mux,
		Fragment:           cfg.Engine.Fragment,
		FragmentPackets:    cfg.Engine.FragmentPackets,
		FragmentLength:     cfg.Engine.FragmentLength,
		FragmentInterval:   cfg.Engine.FragmentInterval,
		FragmentMaxSplit:   cfg.Engine.FragmentMaxSplit,
		MuxConcurrency:     cfg.Engine.MuxConcurrency,
		MuxXudpConcurrency: cfg.Engine.MuxXudpConcurrency,
		MuxXudpProxyUDP443: cfg.Engine.MuxXudpProxyUDP443,
		SniffDestOverride:  cfg.Engine.SniffDestOverride,
		SniffRouteOnly:     cfg.Engine.SniffRouteOnly,
		LogLevel:           cfg.Engine.LogLevel,
		DomainStrategy:     cfg.Engine.DomainStrategy,
		PolicyStrategy:     cfg.Engine.PolicyStrategy,
		PolicyCount:        len(cfg.Engine.PolicyLinks),
		ChainCount:         len(cfg.Engine.ChainLinks),
	}
	if view.Routing == "" {
		view.Routing = config.RoutingGlobal
	}
	if view.Mode == "" {
		view.Mode = config.EngineMozilla
	}
	view.DesiredGeneration = generation
	view.DesiredIdentity = identity
	if view.DesiredIdentity == "" {
		view.DesiredIdentity = engineIdentity(cfg.Engine)
	}
	if engine != nil {
		view.AppliedGeneration = engine.generation
		view.AppliedIdentity = engine.identity
		view.StartedAt = engine.startedAt
		if engine.xray != nil {
			view.ProbeOK = engine.xray.Connected()
			view.ProbeError = engine.xray.ProbeError()
		} else {
			view.ProbeOK = engine.connected
		}
	}
	if engine != nil && engine.xray != nil {
		view.Running = engine.xray.Running()
		view.Up, view.Down = engine.xray.Stats()
		if engine.xrayProfile != nil {
			view.Profile = engine.xrayProfile.Name
			view.Protocol = string(engine.xrayProfile.Protocol)
			view.Server = net.JoinHostPort(engine.xrayProfile.Address, strconv.Itoa(engine.xrayProfile.Port))
		}
	}
	return view
}

// SetEngine selects the connection engine (mozilla or xray) and, for Xray,
// the profile share link (empty keeps the stored one; "-" clears it). The
// link is validated before anything is saved, stored in the private
// config file, and the engine restarts on the change.
func (d *Daemon) SetEngine(mode, link string, options EngineOptions) (XrayView, error) {
	// One SetEngine at a time: concurrent calls used to read the same
	// base config and the older write could win.
	d.engineMu.Lock()
	defer d.engineMu.Unlock()
	mode = strings.ToLower(strings.TrimSpace(mode))
	link = strings.TrimSpace(link)
	switch mode {
	case config.EngineMozilla:
	case config.EngineAether:
		if d.entitlementGate.Load() && !(d.entitlementOpen("connectCurrent") && d.entitlementOpen("connectPsiphon")) {
			return XrayView{}, errors.New("entitlement_closed: this connection is not included in the current license")
		}
	case config.EngineXray:
		if runtime.GOOS == "android" {
			return XrayView{}, errors.New("the Xray engine is driven by the app on Android")
		}
	default:
		return XrayView{}, fmt.Errorf("engine mode %q is not %q, %q, or %q", mode, config.EngineMozilla, config.EngineXray, config.EngineAether)
	}
	d.mu.Lock()
	next := d.cfg
	d.mu.Unlock()
	if link == "-" {
		next.Engine.XrayLink = ""
	} else if link != "" {
		if _, err := xrayprofile.ParseLink(link); err != nil {
			return XrayView{}, fmt.Errorf("the profile link is not usable: %w", err)
		}
		next.Engine.XrayLink = link
	}
	if mode == config.EngineXray && next.Engine.XrayLink == "" {
		return XrayView{}, errors.New("choose a profile first: no Xray profile link is stored")
	}
	if _, err := xrayprofile.ParseLink(next.Engine.XrayLink); mode == config.EngineXray && err != nil {
		return XrayView{}, fmt.Errorf("the stored profile link is not usable: %w", err)
	}
	if options.Routing != nil {
		next.Engine.Routing = strings.ToLower(strings.TrimSpace(*options.Routing))
	}
	if options.Rules != nil {
		next.Engine.Rules = *options.Rules
	}
	if options.RemoteDNS != nil {
		next.Engine.RemoteDNS = strings.TrimSpace(*options.RemoteDNS)
	}
	if options.DirectDNS != nil {
		next.Engine.DirectDNS = strings.TrimSpace(*options.DirectDNS)
	}
	if options.BootstrapDNS != nil {
		next.Engine.BootstrapDNS = strings.TrimSpace(*options.BootstrapDNS)
	}
	if options.DNSHosts != nil {
		next.Engine.DNSHosts = *options.DNSHosts
	}
	if options.DNSQueryStrategy != nil {
		next.Engine.DNSQueryStrategy = strings.TrimSpace(*options.DNSQueryStrategy)
	}
	if options.DNSParallel != nil {
		next.Engine.DNSParallel = *options.DNSParallel
	}
	if options.DNSServeStale != nil {
		next.Engine.DNSServeStale = *options.DNSServeStale
	}
	if options.Sniffing != nil {
		next.Engine.NoSniffing = !*options.Sniffing
	}
	if options.Mux != nil {
		next.Engine.Mux = *options.Mux
	}
	if options.Fragment != nil {
		next.Engine.Fragment = *options.Fragment
	}
	if options.FragmentPackets != nil {
		next.Engine.FragmentPackets = strings.TrimSpace(*options.FragmentPackets)
	}
	if options.FragmentLength != nil {
		next.Engine.FragmentLength = strings.TrimSpace(*options.FragmentLength)
	}
	if options.FragmentInterval != nil {
		next.Engine.FragmentInterval = strings.TrimSpace(*options.FragmentInterval)
	}
	if options.FragmentMaxSplit != nil {
		next.Engine.FragmentMaxSplit = *options.FragmentMaxSplit
	}
	if options.MuxConcurrency != nil {
		next.Engine.MuxConcurrency = *options.MuxConcurrency
	}
	if options.MuxXudpConcurrency != nil {
		next.Engine.MuxXudpConcurrency = *options.MuxXudpConcurrency
	}
	if options.MuxXudpProxyUDP443 != nil {
		next.Engine.MuxXudpProxyUDP443 = strings.TrimSpace(*options.MuxXudpProxyUDP443)
	}
	if options.SniffDestOverride != nil {
		next.Engine.SniffDestOverride = *options.SniffDestOverride
	}
	if options.SniffRouteOnly != nil {
		next.Engine.SniffRouteOnly = *options.SniffRouteOnly
	}
	if options.LogLevel != nil {
		next.Engine.LogLevel = strings.TrimSpace(*options.LogLevel)
	}
	if options.DomainStrategy != nil {
		next.Engine.DomainStrategy = strings.TrimSpace(*options.DomainStrategy)
	}
	if options.PolicyLinks != nil {
		next.Engine.PolicyLinks = *options.PolicyLinks
		for _, link := range next.Engine.PolicyLinks {
			if _, err := xrayprofile.ParseLink(link); err != nil {
				return XrayView{}, fmt.Errorf("a policy group member link is not usable: %w", err)
			}
		}
	}
	if options.PolicyStrategy != nil {
		next.Engine.PolicyStrategy = strings.TrimSpace(*options.PolicyStrategy)
	}
	if options.ChainLinks != nil {
		next.Engine.ChainLinks = *options.ChainLinks
		for _, link := range next.Engine.ChainLinks {
			if _, err := xrayprofile.ParseLink(link); err != nil {
				return XrayView{}, fmt.Errorf("a proxy chain member link is not usable: %w", err)
			}
		}
	}
	next.Engine.Mode = mode
	if err := next.Validate(); err != nil {
		return XrayView{}, err
	}
	if err := config.Save(d.paths.Config, next); err != nil {
		return XrayView{}, err
	}
	identity := engineIdentity(next.Engine)
	d.mu.Lock()
	changed := !reflect.DeepEqual(d.cfg.Engine, next.Engine)
	// Restart not only on a config change: resending the stored
	// config while a different engine (or none, or a stopped Xray)
	// is running must still apply it.
	applied := d.engine != nil && d.engine.identity == identity &&
		(mode != config.EngineXray || (d.engine.xray != nil && d.engine.xray.Running()))
	d.cfg = next
	if changed || !applied {
		d.engineGeneration++
		d.engineIdentity = identity
	}
	view := d.xrayViewLocked(d.engine)
	d.mu.Unlock()
	if changed || !applied {
		logx.Info("engine mode=%s generation=%d", mode, view.DesiredGeneration)
		// A mode switch (or re-apply) cancels a probing/rolling-back
		// Aether switch at once; the restart's new switch queues
		// behind its bounded cleanup instead of failing busy.
		d.aetherStop()
		d.RequestRestart()
	}
	return view, nil
}

// XrayDelay measures the stored (or given) profile's real delay through a
// throwaway Xray instance, without touching the running engine.
func (d *Daemon) XrayDelay(link string) (int64, error) {
	link = strings.TrimSpace(link)
	if link == "" {
		link = d.config().Engine.XrayLink
	}
	if link == "" {
		return -1, errors.New("no Xray profile link is stored")
	}
	return xrayengine.MeasureDelay(link, 12*time.Second)
}

func (s *dashboardServer) handleEngine(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Mode               string                     `json:"mode"`
		Link               string                     `json:"link"`
		Routing            *string                    `json:"routing"`
		Rules              *[]xrayprofile.RoutingRule `json:"routing_rules"`
		RemoteDNS          *string                    `json:"remote_dns"`
		DirectDNS          *string                    `json:"direct_dns"`
		BootstrapDNS       *string                    `json:"bootstrap_dns"`
		DNSHosts           *map[string]string         `json:"dns_hosts"`
		DNSQueryStrategy   *string                    `json:"dns_query_strategy"`
		DNSParallel        *bool                      `json:"dns_parallel"`
		DNSServeStale      *bool                      `json:"dns_serve_stale"`
		Sniffing           *bool                      `json:"sniffing"`
		Mux                *bool                      `json:"mux"`
		Fragment           *bool                      `json:"fragment"`
		FragmentPackets    *string                    `json:"fragment_packets"`
		FragmentLength     *string                    `json:"fragment_length"`
		FragmentInterval   *string                    `json:"fragment_interval"`
		FragmentMaxSplit   *int                       `json:"fragment_max_split"`
		MuxConcurrency     *int                       `json:"mux_concurrency"`
		MuxXudpConcurrency *int                       `json:"mux_xudp_concurrency"`
		MuxXudpProxyUDP443 *string                    `json:"mux_xudp_proxy_udp443"`
		SniffDestOverride  *[]string                  `json:"sniff_dest_override"`
		SniffRouteOnly     *bool                      `json:"sniff_route_only"`
		LogLevel           *string                    `json:"log_level"`
		DomainStrategy     *string                    `json:"domain_strategy"`
		PolicyLinks        *[]string                  `json:"policy_links"`
		PolicyStrategy     *string                    `json:"policy_strategy"`
		ChainLinks         *[]string                  `json:"chain_links"`
	}
	if !readJSON(w, r, &in) {
		return
	}
	view, err := s.d.SetEngine(in.Mode, in.Link, EngineOptions{
		Routing: in.Routing, Rules: in.Rules, RemoteDNS: in.RemoteDNS, DirectDNS: in.DirectDNS, BootstrapDNS: in.BootstrapDNS, DNSHosts: in.DNSHosts, DNSQueryStrategy: in.DNSQueryStrategy, DNSParallel: in.DNSParallel, DNSServeStale: in.DNSServeStale,
		Sniffing: in.Sniffing, Mux: in.Mux,
		Fragment: in.Fragment, FragmentPackets: in.FragmentPackets, FragmentLength: in.FragmentLength, FragmentInterval: in.FragmentInterval, FragmentMaxSplit: in.FragmentMaxSplit,
		MuxConcurrency: in.MuxConcurrency, MuxXudpConcurrency: in.MuxXudpConcurrency, MuxXudpProxyUDP443: in.MuxXudpProxyUDP443,
		SniffDestOverride: in.SniffDestOverride, SniffRouteOnly: in.SniffRouteOnly, LogLevel: in.LogLevel, DomainStrategy: in.DomainStrategy,
		PolicyLinks: in.PolicyLinks, PolicyStrategy: in.PolicyStrategy,
		ChainLinks: in.ChainLinks,
	})
	if err != nil {
		writeError(w, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, view)
}

func (s *dashboardServer) handleEngineDelay(w http.ResponseWriter, r *http.Request) {
	var in struct {
		Link string `json:"link"`
	}
	if !readJSON(w, r, &in) {
		return
	}
	ms, err := s.d.XrayDelay(in.Link)
	if err != nil {
		writeError(w, http.StatusBadGateway, err.Error())
		return
	}
	writeJSON(w, http.StatusOK, map[string]int64{"delay_ms": ms})
}

// startXrayEngine builds the proxyEngine for Xray mode: the listener and
// TUN serving are startEngine's, with the routed opener dialing through
// the embedded Xray. No Mozilla account is needed or touched.
func (d *Daemon) startXrayEngine(cfg config.Config, ln net.Listener) (*proxyEngine, error) {
	profile, err := xrayprofile.ParseLink(cfg.Engine.XrayLink)
	if err != nil {
		_ = ln.Close()
		return nil, fmt.Errorf("the stored Xray profile link is not usable: %w", err)
	}
	port, err := freeLoopbackPort()
	if err != nil {
		_ = ln.Close()
		return nil, err
	}
	sniffing := !cfg.Engine.NoSniffing
	configOptions, err := xrayengine.Options{
		Routing:            cfg.Engine.Routing,
		Rules:              cfg.Engine.Rules,
		RemoteDNS:          cfg.Engine.RemoteDNS,
		DirectDNS:          cfg.Engine.DirectDNS,
		BootstrapDNS:       cfg.Engine.BootstrapDNS,
		DNSHosts:           cfg.Engine.DNSHosts,
		DNSQueryStrategy:   cfg.Engine.DNSQueryStrategy,
		DNSParallel:        cfg.Engine.DNSParallel,
		DNSServeStale:      cfg.Engine.DNSServeStale,
		Sniffing:           &sniffing,
		Mux:                cfg.Engine.Mux,
		Fragment:           cfg.Engine.Fragment,
		FragmentPackets:    cfg.Engine.FragmentPackets,
		FragmentLength:     cfg.Engine.FragmentLength,
		FragmentInterval:   cfg.Engine.FragmentInterval,
		FragmentMaxSplit:   cfg.Engine.FragmentMaxSplit,
		MuxConcurrency:     cfg.Engine.MuxConcurrency,
		MuxXudpConcurrency: cfg.Engine.MuxXudpConcurrency,
		MuxXudpProxyUDP443: cfg.Engine.MuxXudpProxyUDP443,
		SniffDestOverride:  cfg.Engine.SniffDestOverride,
		SniffRouteOnly:     cfg.Engine.SniffRouteOnly,
		LogLevel:           cfg.Engine.LogLevel,
		DomainStrategy:     cfg.Engine.DomainStrategy,
		PolicyLinks:        cfg.Engine.PolicyLinks,
		PolicyStrategy:     cfg.Engine.PolicyStrategy,
		ChainLinks:         cfg.Engine.ChainLinks,
	}.ConfigOptions(port)
	if err != nil {
		_ = ln.Close()
		return nil, err
	}
	xcfg, err := xrayprofile.BuildConfig(profile, configOptions)
	if err != nil {
		_ = ln.Close()
		return nil, err
	}
	xray := &xrayengine.Engine{}
	if err := xray.Start(xcfg); err != nil {
		_ = ln.Close()
		return nil, fmt.Errorf("starting the Xray engine: %w", err)
	}
	engine := &proxyEngine{
		cfg:             cfg,
		statusFile:      d.paths.Status,
		listener:        ln,
		transport:       "xray",
		startedAt:       time.Now(),
		xray:            xray,
		xrayProfile:     profile,
		selected:        proxy.Candidate{Addr: net.JoinHostPort(profile.Address, strconv.Itoa(profile.Port))},
		selectionSource: "xray_profile",
	}
	engine.idle.lastUsed = engine.startedAt
	socksUser, socksPassword := xray.SocksCredentials()
	routed := proxy.NewRoutedOpener(&xrayUpstream{
		socksAddr: net.JoinHostPort("127.0.0.1", strconv.Itoa(port)),
		user:      socksUser, password: socksPassword,
	})
	routed.SetRouter(d.currentRouter())
	routed.SetUDPAllPorts(true)
	engine.routed = routed
	socks := proxy.NewSOCKSServer(routed, config.HandshakeTimeout, config.IdleTimeout, cfg.Proxy.MaxConnections)
	d.applyProxyAuth(cfg, engine, socks)
	socks.Notices = d.notices
	socks.Conns, socks.Transport = d.conns, engine.currentTransport
	engine.socks = socks
	go proxy.ServeSOCKS(ln, socks)
	tunUser, tunPassword := d.tunCredentials()
	tunSOCKS := proxy.NewSOCKSServer(routed, config.HandshakeTimeout, config.IdleTimeout, tunMaxConnections)
	tunSOCKS.Auth = proxy.SOCKSCredentials(tunUser, tunPassword)
	tunSOCKS.Notices = d.notices
	tunSOCKS.Conns, tunSOCKS.Inbound, tunSOCKS.Transport = d.conns, "tun", engine.currentTransport
	tunSOCKS.Allow, tunSOCKS.AllowUDP = d.TunnelAllows, d.TunnelAllowsUDP
	engine.tunSOCKS = tunSOCKS
	if err := proxy.WriteIdleStatus(engine.statusFile, proxy.StatusSleeping); err != nil {
		logx.Warn("writing status file failed path=%s err=%s", engine.statusFile, logx.Err(err))
	}
	logx.Info("Xray engine started listen=%s profile=%q protocol=%s server=%s", ln.Addr().String(), logx.Server(profile.Name), profile.Protocol, logx.Server(engine.selected.Addr))
	go d.autoTest(engine, "xray engine started")
	return engine, nil
}

func freeLoopbackPort() (int, error) {
	l, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		return 0, err
	}
	defer l.Close()
	return l.Addr().(*net.TCPAddr).Port, nil
}

// xrayUpstream opens tunnels through the embedded Xray's socks inbound
// (or the Aether session's exit, which takes no login: user is "").
// The destination name travels in the socks request, so it is resolved by
// Xray/the server, never locally.
type xrayUpstream struct {
	socksAddr      string
	user, password string
}

func (u *xrayUpstream) OpenTunnel(authority string) (net.Conn, error) {
	var auth *socksproxy.Auth
	if u.user != "" {
		auth = &socksproxy.Auth{User: u.user, Password: u.password}
	}
	dialer, err := socksproxy.SOCKS5("tcp", u.socksAddr, auth, &net.Dialer{Timeout: 10 * time.Second})
	if err != nil {
		return nil, err
	}
	ctx, cancel := context.WithTimeout(context.Background(), config.ConnectTimeout)
	defer cancel()
	conn, err := dialer.(socksproxy.ContextDialer).DialContext(ctx, "tcp", authority)
	if err != nil {
		return nil, proxy.NotConnected(fmt.Errorf("through the Xray profile: %w", err))
	}
	return conn, nil
}

// OpenUDP associates a UDP relay with Xray's socks inbound (RFC 1928 UDP
// ASSOCIATE); the association lives as long as its TCP control connection.
func (u *xrayUpstream) OpenUDP(authority, _ string) (proxy.UDPTunnel, error) {
	host, portText, err := net.SplitHostPort(authority)
	if err != nil {
		return nil, err
	}
	port, err := strconv.ParseUint(portText, 10, 16)
	if err != nil {
		return nil, err
	}
	ctrl, err := net.DialTimeout("tcp", u.socksAddr, 10*time.Second)
	if err != nil {
		return nil, proxy.NotConnected(err)
	}
	fail := func(err error) (proxy.UDPTunnel, error) {
		_ = ctrl.Close()
		return nil, proxy.NotConnected(fmt.Errorf("through the Xray profile: %w", err))
	}
	_ = ctrl.SetDeadline(time.Now().Add(10 * time.Second))
	if err := u.socksHandshake(ctrl); err != nil {
		return fail(err)
	}
	if _, err := ctrl.Write([]byte{5, 3, 0, 1, 0, 0, 0, 0, 0, 0}); err != nil {
		return fail(err)
	}
	head := make([]byte, 4)
	if _, err := readFull(ctrl, head); err != nil || head[0] != 5 || head[1] != 0 {
		return fail(errors.New("socks5 UDP associate refused"))
	}
	relay, err := readSocksAddr(ctrl, head[3])
	if err != nil {
		return fail(err)
	}
	relay = normalizeRelay(relay, ctrl.RemoteAddr())
	_ = ctrl.SetDeadline(time.Time{})
	udp, err := net.Dial("udp", relay)
	if err != nil {
		return fail(err)
	}
	header, err := socksUDPHeader(host, uint16(port))
	if err != nil {
		_ = udp.Close()
		return fail(err)
	}
	return &xrayUDPTunnel{ctrl: ctrl, udp: udp, header: header}, nil
}

// socksHandshake is the RFC 1928 greeting plus, when the inbound
// asks for it, the RFC 1929 username/password subnegotiation. The
// Xray inbound always asks (its per-start login); the Aether exit
// does not, and no login is offered there.
func (u *xrayUpstream) socksHandshake(ctrl net.Conn) error {
	methods := []byte{5, 1, 0}
	if u.user != "" {
		methods = []byte{5, 2, 0, 2}
	}
	if _, err := ctrl.Write(methods); err != nil {
		return err
	}
	reply := make([]byte, 2)
	if _, err := readFull(ctrl, reply); err != nil || reply[0] != 5 {
		return errors.New("socks5 handshake refused")
	}
	switch reply[1] {
	case 0: // no authentication
		return nil
	case 2: // username/password
		if u.user == "" || len(u.user) > 255 || len(u.password) > 255 {
			return errors.New("socks5 handshake refused")
		}
		auth := []byte{1, byte(len(u.user))}
		auth = append(auth, u.user...)
		auth = append(auth, byte(len(u.password)))
		auth = append(auth, u.password...)
		if _, err := ctrl.Write(auth); err != nil {
			return err
		}
		if _, err := readFull(ctrl, reply); err != nil || reply[0] != 1 || reply[1] != 0 {
			return errors.New("socks5 login refused")
		}
		return nil
	default:
		return errors.New("socks5 handshake refused")
	}
}

func readFull(conn net.Conn, buf []byte) (int, error) {
	n := 0
	for n < len(buf) {
		m, err := conn.Read(buf[n:])
		n += m
		if err != nil {
			return n, err
		}
	}
	return n, nil
}

// normalizeRelay replaces an unspecified relay address (0.0.0.0 or ::,
// which Xray answers) with the address the control connection went to,
// as the health test already did; dialing 0.0.0.0 itself does not reach
// the relay on every system.
func normalizeRelay(relay string, remote net.Addr) string {
	host, port, err := net.SplitHostPort(relay)
	if err != nil {
		return relay
	}
	ip := net.ParseIP(host)
	if ip == nil || !ip.IsUnspecified() {
		return relay
	}
	if tcp, ok := remote.(*net.TCPAddr); ok && tcp.IP != nil {
		return net.JoinHostPort(tcp.IP.String(), port)
	}
	return relay
}

// readSocksAddr reads a socks5 address (after its type byte) and returns
// host:port.
func readSocksAddr(conn net.Conn, atyp byte) (string, error) {
	var host string
	switch atyp {
	case 1:
		b := make([]byte, 4)
		if _, err := readFull(conn, b); err != nil {
			return "", err
		}
		host = net.IP(b).String()
	case 3:
		var l [1]byte
		if _, err := readFull(conn, l[:]); err != nil {
			return "", err
		}
		b := make([]byte, int(l[0]))
		if _, err := readFull(conn, b); err != nil {
			return "", err
		}
		host = string(b)
	case 4:
		b := make([]byte, 16)
		if _, err := readFull(conn, b); err != nil {
			return "", err
		}
		host = net.IP(b).String()
	default:
		return "", fmt.Errorf("socks5 address type %d", atyp)
	}
	var p [2]byte
	if _, err := readFull(conn, p[:]); err != nil {
		return "", err
	}
	return net.JoinHostPort(host, strconv.Itoa(int(binary.BigEndian.Uint16(p[:])))), nil
}

// socksUDPHeader is the RFC 1928 UDP header for one destination.
func socksUDPHeader(host string, port uint16) ([]byte, error) {
	header := []byte{0, 0, 0}
	if ip := net.ParseIP(host); ip != nil {
		if ip4 := ip.To4(); ip4 != nil {
			header = append(header, 1)
			header = append(header, ip4...)
		} else {
			header = append(header, 4)
			header = append(header, ip.To16()...)
		}
	} else {
		if len(host) > 255 {
			return nil, errors.New("destination name too long")
		}
		header = append(header, 3, byte(len(host)))
		header = append(header, host...)
	}
	return binary.BigEndian.AppendUint16(header, port), nil
}

type xrayUDPTunnel struct {
	ctrl   net.Conn
	udp    net.Conn
	header []byte
}

func (t *xrayUDPTunnel) WritePacket(p []byte) error {
	_, err := t.udp.Write(append(append([]byte(nil), t.header...), p...))
	if errors.Is(err, net.ErrClosed) {
		return err
	}
	return nil
}

func (t *xrayUDPTunnel) ReadPacket(p []byte) (int, error) {
	buf := make([]byte, len(p)+512)
	for {
		n, err := t.udp.Read(buf)
		if err != nil {
			return 0, err
		}
		if n < 4 || buf[2] != 0 { // RSV, FRAG: fragments are dropped
			continue
		}
		off := 4
		switch buf[3] {
		case 1:
			off += 4
		case 3:
			if n < 5 {
				continue
			}
			off += 1 + int(buf[4])
		case 4:
			off += 16
		default:
			continue
		}
		off += 2 // port
		if off > n {
			continue
		}
		return copy(p, buf[off:n]), nil
	}
}

func (t *xrayUDPTunnel) Close() error {
	_ = t.udp.Close()
	return t.ctrl.Close()
}
