package desktop

import (
	"context"
	"encoding/binary"
	"fmt"
	"net"
	"strings"
	"time"
)

// The TUN health probe: before TunOn is declared, a DNS query to the
// TUN's FakeDNS and a TCP connection to the fake address it answers
// must both pass, from the adapter's own source address so the traffic
// really enters the TUN (the core's other sockets are bound outside
// it). Adapter-up used to count as on, so a blackholed TUN showed
// connected with no traffic passing.
const (
	tunHealthDNS  = "198.18.0.2:53"
	tunHealthSrc  = "198.18.0.1"
	tunHealthName = "www.gstatic.com"
)

// tunHealthCheck is replaced in tests.
var tunHealthCheck = func(ctx context.Context) error {
	deadline := time.Now().Add(12 * time.Second)
	var last error
	for {
		last = tunHealthOnce(ctx)
		if last == nil {
			return nil
		}
		if ctx.Err() != nil || time.Now().After(deadline) {
			return last
		}
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-time.After(time.Second):
		}
	}
}

func tunHealthOnce(ctx context.Context) error {
	return tunHealthProbe(ctx, tunHealthDNS, tunHealthSrc, tunHealthName, 443)
}

func tunHealthProbe(ctx context.Context, dnsAddr, srcIP, name string, tcpPort int) error {
	fake, err := tunDNSQuery(ctx, dnsAddr, srcIP, name)
	if err != nil {
		return fmt.Errorf("DNS through the TUN failed: %w", err)
	}
	dialer := net.Dialer{Timeout: 4 * time.Second}
	if srcIP != "" {
		dialer.LocalAddr = &net.TCPAddr{IP: net.ParseIP(srcIP)}
	}
	conn, err := dialer.DialContext(ctx, "tcp", net.JoinHostPort(fake, fmt.Sprint(tcpPort)))
	if err != nil {
		return fmt.Errorf("TCP through the TUN to %s (%s) failed: %w", name, fake, err)
	}
	_ = conn.Close()
	return nil
}

var tunDNSQuery = func(ctx context.Context, dnsAddr, srcIP, name string) (string, error) {
	dialer := net.Dialer{Timeout: 3 * time.Second}
	if srcIP != "" {
		dialer.LocalAddr = &net.UDPAddr{IP: net.ParseIP(srcIP)}
	}
	conn, err := dialer.DialContext(ctx, "udp", dnsAddr)
	if err != nil {
		return "", err
	}
	defer conn.Close()
	_ = conn.SetDeadline(time.Now().Add(3 * time.Second))
	query := dnsQuery(0xB10C, name)
	if _, err := conn.Write(query); err != nil {
		return "", err
	}
	buf := make([]byte, 2048)
	n, err := conn.Read(buf)
	if err != nil {
		return "", err
	}
	return dnsAnswerA(buf[:n])
}

func dnsQuery(id uint16, name string) []byte {
	var q []byte
	q = binary.BigEndian.AppendUint16(q, id)
	q = binary.BigEndian.AppendUint16(q, 0x0100) // recursion desired
	q = binary.BigEndian.AppendUint16(q, 1)
	q = binary.BigEndian.AppendUint16(q, 0)
	q = binary.BigEndian.AppendUint16(q, 0)
	q = binary.BigEndian.AppendUint16(q, 0)
	for _, label := range strings.Split(name, ".") {
		q = append(q, byte(len(label)))
		q = append(q, label...)
	}
	q = append(q, 0)
	q = binary.BigEndian.AppendUint16(q, 1) // A
	q = binary.BigEndian.AppendUint16(q, 1) // IN
	return q
}

func dnsAnswerA(msg []byte) (string, error) {
	if len(msg) < 12 {
		return "", fmt.Errorf("short DNS reply")
	}
	qd := int(binary.BigEndian.Uint16(msg[4:6]))
	an := int(binary.BigEndian.Uint16(msg[6:8]))
	off := 12
	skipName := func() error {
		for {
			if off >= len(msg) {
				return fmt.Errorf("truncated DNS reply")
			}
			l := int(msg[off])
			if l == 0 {
				off++
				return nil
			}
			if l&0xC0 == 0xC0 {
				off += 2
				return nil
			}
			off += 1 + l
		}
	}
	for i := 0; i < qd; i++ {
		if err := skipName(); err != nil {
			return "", err
		}
		off += 4
	}
	for i := 0; i < an; i++ {
		if err := skipName(); err != nil {
			return "", err
		}
		if off+10 > len(msg) {
			return "", fmt.Errorf("truncated DNS answer")
		}
		typ := binary.BigEndian.Uint16(msg[off : off+2])
		rdlen := int(binary.BigEndian.Uint16(msg[off+8 : off+10]))
		off += 10
		if off+rdlen > len(msg) {
			return "", fmt.Errorf("truncated DNS answer")
		}
		if typ == 1 && rdlen == 4 {
			return net.IP(msg[off : off+4]).String(), nil
		}
		off += rdlen
	}
	return "", fmt.Errorf("DNS reply has no A record")
}
