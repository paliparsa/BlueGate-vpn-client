package service

import (
	"context"
	"errors"
	"net"
	"net/http"
	"net/netip"
	"strings"
	"time"
)

// Browser-session diagnostic endpoints must not probe the LAN. The app
// (local token, loopback only) may still test a LAN proxy/DNS/relay.

func publicAddr(ip netip.Addr) bool {
	ip = ip.Unmap()
	return ip.IsGlobalUnicast() && !ip.IsPrivate() && !ip.IsLoopback() &&
		!ip.IsLinkLocalUnicast() && !ip.IsLinkLocalMulticast() &&
		!ip.IsMulticast() && !ip.IsUnspecified()
}

// requirePublicHost rejects IP literals and hostnames resolving to
// non-public addresses. Resolution failure is left to the test itself.
func requirePublicHost(ctx context.Context, host string) error {
	host = strings.Trim(strings.TrimSpace(host), "[]")
	if host == "" || strings.EqualFold(host, "localhost") {
		return errors.New("private or local addresses can only be tested from the app")
	}
	if ip, err := netip.ParseAddr(host); err == nil {
		if !publicAddr(ip) {
			return errors.New("private or local addresses can only be tested from the app")
		}
		return nil
	}
	ctx, cancel := context.WithTimeout(ctx, 5*time.Second)
	defer cancel()
	ips, err := net.DefaultResolver.LookupNetIP(ctx, "ip", host)
	if err != nil {
		return nil
	}
	for _, ip := range ips {
		if !publicAddr(ip) {
			return errors.New("private or local addresses can only be tested from the app")
		}
	}
	return nil
}

func browserMayProbe(r *http.Request, d *Daemon) bool {
	return d.hasLocalToken(r)
}
