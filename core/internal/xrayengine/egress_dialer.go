//go:build windows || darwin || (linux && !android)

package xrayengine

import (
	"context"
	"fmt"
	"net"
	"net/netip"
	"strings"
	"sync"
	"syscall"
	"time"

	xnet "github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/transport/internet"
	"github.com/xtls/xray-core/transport/internet/decoy"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/egress"
	"github.com/paliparsa/BlueGate-vpn-client/core/internal/logx"
)

// egressDialer is Xray's system dialer on the desktop. While no TUN
// runs it delegates to Xray's default dialer unchanged (sockopts and
// protector controllers included). While a TUN runs, Xray's own
// outbound sockets must leave through the physical network: a dial
// that entered the TUN would come back to this core and loop through
// Xray again until it timed out (the v1.65.5 Windows TUN lag). So the
// destination name is resolved with the physical network's DNS (the
// system resolver answers with the TUN's FakeDNS addresses) and the
// socket is bound outside the TUN by egress.Control. A failed bind
// fails the dial: Xray's default dialer only logs controller errors
// and dials unbound, which is exactly the loop, so this path is
// fail-closed.
type egressDialer struct {
	delegate internet.SystemDialer
	tunOn    func() bool
	lookup   func(ctx context.Context, host string) ([]netip.Addr, error)
	control  func(network, address string, c syscall.RawConn) error
	// decoyWrap is injectable for tests; nil uses decoy.NewConn.
	decoyWrap func(ctx context.Context, conn net.Conn, opt *decoy.Option, controllers []decoy.Controller) (net.Conn, error)
}

var (
	egressDialerOnce      sync.Once
	egressDialerInstalled bool
	sockoptWarnOnce       sync.Once
)

// ensureEgressDialer installs the desktop egress dialer once, before
// the first Xray instance starts.
func ensureEgressDialer() {
	egressDialerOnce.Do(func() {
		internet.UseAlternativeSystemDialer(&egressDialer{
			delegate: &internet.DefaultSystemDialer{},
			tunOn: func() bool {
				_, _, ok := egress.Tun()
				return ok
			},
			lookup:  egress.LookupNetIP,
			control: egress.Control,
		})
		egressDialerInstalled = true
	})
}

func (d *egressDialer) DestIpAddress() net.IP { return nil }

func (d *egressDialer) Dial(ctx context.Context, src xnet.Address, dest xnet.Destination, sockopt *internet.SocketConfig) (net.Conn, error) {
	if !d.tunOn() || dest.Network == xnet.Network_UNIX {
		return d.delegate.Dial(ctx, src, dest, sockopt)
	}
	var decoyOpt *decoy.Option
	if sockopt != nil && sockopt.DialMode != "" {
		opt, err := internet.CheckDialMode(sockopt.DialMode)
		if err != nil {
			return nil, fmt.Errorf("decoy222_invalid_dial_mode: %w", err)
		}
		if opt == nil {
			return nil, fmt.Errorf("dial_mode_unsupported_in_tun: %s", sockopt.DialMode)
		}
		if opt.Embedded() {
			return nil, fmt.Errorf("decoy222_embed_unsupported_in_tun")
		}
		decoyOpt = opt
	}
	addrs, err := d.resolve(ctx, dest.Address)
	if err != nil {
		return nil, err
	}
	var lastErr error
	for _, addr := range addrs {
		var conn net.Conn
		if dest.Network == xnet.Network_UDP {
			conn, err = d.dialUDP(ctx, src, addr, dest.Port, sockopt)
		} else {
			conn, err = d.dialTCP(ctx, src, addr, dest.Port, sockopt)
		}
		if err == nil {
			if decoyOpt != nil && dest.Network == xnet.Network_TCP {
				target := netip.AddrPortFrom(addr, uint16(dest.Port)).String()
				wrap := d.decoyWrap
				if wrap == nil {
					wrap = decoy.NewConn
				}
				// Hop probes get the same physical-interface
				// control as the main socket, so no probe can
				// enter the TUN and loop or leak.
				wrapped, werr := wrap(ctx, conn, decoyOpt, []decoy.Controller{d.controlFor(target, sockopt)})
				if werr != nil {
					conn.Close()
					if strings.Contains(strings.ToLower(werr.Error()), "not supported") ||
						strings.Contains(strings.ToLower(werr.Error()), "unsupported") {
						return nil, fmt.Errorf("decoy222_unsupported_platform: %w", werr)
					}
					return nil, fmt.Errorf("decoy222_handshake_failed: %w", werr)
				}
				return wrapped, nil
			}
			if decoyOpt != nil && dest.Network == xnet.Network_UDP {
				logx.Warn("decoy222: UDP dial sent without decoy (TCP only), still bound outside TUN")
			}
			return conn, nil
		}
		lastErr = err
		if ctx.Err() != nil {
			break
		}
	}
	if lastErr == nil {
		lastErr = fmt.Errorf("no address for %s", dest.Address.String())
	}
	return nil, lastErr
}

func (d *egressDialer) resolve(ctx context.Context, addr xnet.Address) ([]netip.Addr, error) {
	if addr.Family().IsIP() {
		ip, ok := netip.AddrFromSlice(addr.IP())
		if !ok {
			return nil, fmt.Errorf("invalid destination address %s", addr.String())
		}
		return []netip.Addr{ip.Unmap()}, nil
	}
	return d.lookup(ctx, addr.Domain())
}

// controlFor is the socket control for one outbound socket to target:
// the registered controllers (the Android protector shape; none on
// the desktop normally), then the egress bind, which must succeed.
func (d *egressDialer) controlFor(target string, sockopt *internet.SocketConfig) func(network, address string, c syscall.RawConn) error {
	return func(network, address string, c syscall.RawConn) error {
		for _, ctl := range internet.Controllers {
			if err := ctl(network, target, c); err != nil {
				return err
			}
		}
		if err := d.control(network, target, c); err != nil {
			return err
		}
		return applyEgressSockopt(network, c, sockopt)
	}
}

func (d *egressDialer) dialTCP(ctx context.Context, src xnet.Address, addr netip.Addr, port xnet.Port, sockopt *internet.SocketConfig) (net.Conn, error) {
	target := netip.AddrPortFrom(addr, uint16(port)).String()
	network := "tcp4"
	if addr.Is6() {
		network = "tcp6"
	}
	keepAliveConfig := net.KeepAliveConfig{Enable: true, Idle: 45 * time.Second, Interval: 45 * time.Second, Count: -1}
	var keepAlive time.Duration
	if sockopt != nil {
		if sockopt.TcpKeepAliveIdle*sockopt.TcpKeepAliveInterval < 0 {
			return nil, fmt.Errorf("invalid TcpKeepAliveIdle or TcpKeepAliveInterval value: %d %d", sockopt.TcpKeepAliveIdle, sockopt.TcpKeepAliveInterval)
		}
		if sockopt.TcpKeepAliveIdle < 0 || sockopt.TcpKeepAliveInterval < 0 {
			keepAlive = -1
			keepAliveConfig.Enable = false
		}
		if sockopt.TcpKeepAliveIdle > 0 {
			keepAliveConfig.Idle = time.Duration(sockopt.TcpKeepAliveIdle) * time.Second
		}
		if sockopt.TcpKeepAliveInterval > 0 {
			keepAliveConfig.Interval = time.Duration(sockopt.TcpKeepAliveInterval) * time.Second
		}
	}
	dialer := &net.Dialer{
		Timeout:         16 * time.Second,
		LocalAddr:       srcAddr(src, false),
		KeepAlive:       keepAlive,
		KeepAliveConfig: keepAliveConfig,
		Control:         d.controlFor(target, sockopt),
	}
	if sockopt != nil && sockopt.TcpMptcp {
		dialer.SetMultipathTCP(true)
	}
	return dialer.DialContext(ctx, network, target)
}

func (d *egressDialer) dialUDP(ctx context.Context, src xnet.Address, addr netip.Addr, port xnet.Port, sockopt *internet.SocketConfig) (net.Conn, error) {
	target := netip.AddrPortFrom(addr, uint16(port))
	network := "udp4"
	wildcard := net.IPv4zero
	if addr.Is6() {
		network = "udp6"
		wildcard = net.IPv6zero
	}
	local := srcAddr(src, true)
	if local == nil {
		local = &net.UDPAddr{IP: wildcard, Port: 0}
	}
	// The bind is chosen for the destination, not the wildcard listen
	// address, so a destination on a second LAN keeps its route.
	lc := net.ListenConfig{Control: d.controlFor(target.String(), sockopt)}
	pc, err := lc.ListenPacket(ctx, network, local.String())
	if err != nil {
		return nil, err
	}
	return &xnet.PacketConnWrapper{
		PacketConn: pc,
		Dest:       &net.UDPAddr{IP: addr.AsSlice(), Port: int(port)},
	}, nil
}

func srcAddr(src xnet.Address, udp bool) net.Addr {
	if src == nil || src == xnet.AnyIP || src == xnet.AnyIPv6 || !src.Family().IsIP() {
		return nil
	}
	if udp {
		return &net.UDPAddr{IP: src.IP(), Port: 0}
	}
	return &net.TCPAddr{IP: src.IP(), Port: 0}
}

// applyEgressSockopt applies what the egress path can of a sockopt
// and says so once for the rest, instead of dropping it silently.
// tcpUserTimeout is applied on Linux (the only platform Xray itself
// applies it on); keepalive and MPTCP are the dialer's, above.
func applyEgressSockopt(network string, c syscall.RawConn, sockopt *internet.SocketConfig) error {
	if sockopt == nil {
		return nil
	}
	if sockopt.TcpUserTimeout > 0 {
		if err := applyTCPUserTimeout(c, sockopt.TcpUserTimeout); err != nil {
			logx.Debug("xray egress: tcpUserTimeout not applied err=%s", logx.Err(err))
		}
	}
	if sockopt.Mark != 0 || sockopt.Tfo != 0 || sockopt.Interface != "" ||
		sockopt.TcpCongestion != "" || sockopt.TcpWindowClamp != 0 ||
		sockopt.TcpMaxSeg != 0 || len(sockopt.CustomSockopt) > 0 {
		sockoptWarnOnce.Do(func() {
			logx.Warn("xray egress: some sockopt settings are not applied while TUN is on (the physical-interface bind takes their place)")
		})
	}
	return nil
}
