//go:build !windows && !darwin && (!linux || android)

package xrayengine

// On Android the VpnService protect callback keeps Xray's sockets
// out of the VPN; there is no desktop TUN egress dialer.
var egressDialerInstalled bool

func ensureEgressDialer() {}
