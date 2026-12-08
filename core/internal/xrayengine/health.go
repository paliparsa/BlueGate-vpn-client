package xrayengine

import (
	"bytes"
	"context"
	"encoding/binary"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"strconv"
	"strings"
	"time"

	"golang.org/x/net/proxy"

	"github.com/paliparsa/BlueGate-vpn-client/core/internal/xrayprofile"
)

// Config health test (Patt-feature package 5): one throwaway Xray
// instance per profile, probed through its socks inbound for exit
// IP/country, download/upload speed, and UDP reachability. Data use
// is bounded and stated in the UI before the test starts: at most
// HealthDownloadBytes down and HealthUploadBytes up per profile,
// plus small probe overhead.
const (
	HealthDownloadBytes = 10_000_000
	HealthUploadBytes   = 5_000_000
)

// Health is one profile's health-test result. OK means the profile
// carried the exit-IP probe; the other fields are best-effort and
// stay zero when their probe failed (Error says why, joined).
type Health struct {
	OK            bool   `json:"ok"`
	IP            string `json:"ip,omitempty"`
	Country       string `json:"country,omitempty"`
	DownloadBps   int64  `json:"download_bps"`
	UploadBps     int64  `json:"upload_bps"`
	DownloadBytes int64  `json:"download_bytes"`
	UploadBytes   int64  `json:"upload_bytes"`
	UDPOK         bool   `json:"udp_ok"`
	UDPms         int64  `json:"udp_ms"`
	Error         string `json:"error,omitempty"`
}

// Probe endpoints; vars so tests can point them at local servers.
var (
	healthTraceURL    = "https://www.cloudflare.com/cdn-cgi/trace"
	healthDownloadURL = "https://speed.cloudflare.com/__down?bytes=" + strconv.Itoa(HealthDownloadBytes)
	healthUploadURL   = "https://speed.cloudflare.com/__up"
	healthDNSServer   = "1.1.1.1:53"
)

// MeasureHealth runs the health probes through a throwaway instance
// for the link. A profile that cannot connect returns OK=false with
// the probe error, not a Go error; a Go error means the link itself
// was unusable.
func MeasureHealth(link string, timeout time.Duration) (Health, error) {
	p, err := xrayprofile.ParseLink(link)
	if err != nil {
		return Health{}, err
	}
	inst, port, err := startThrowaway(p)
	if err != nil {
		return Health{}, err
	}
	defer inst.Close()
	return probeHealth(port, timeout), nil
}

func probeHealth(socksPort int, timeout time.Duration) Health {
	var h Health
	var errs []string
	dialer, err := proxy.SOCKS5("tcp", fmt.Sprintf("127.0.0.1:%d", socksPort), nil, proxy.Direct)
	if err != nil {
		h.Error = err.Error()
		return h
	}
	// One overall budget for every probe, not one per probe.
	ctx, cancel := context.WithTimeout(context.Background(), timeout)
	defer cancel()
	client := &http.Client{
		Timeout:   timeout,
		Transport: &http.Transport{DialContext: dialer.(proxy.ContextDialer).DialContext},
	}
	defer client.CloseIdleConnections()

	// Exit IP + country first: if this cannot get through, the
	// profile is broken and the speed probes would only waste time.
	ip, country, err := probeTrace(ctx, client)
	if err != nil {
		h.Error = err.Error()
		return h
	}
	h.OK = true
	h.IP = ip
	h.Country = country

	if bps, n, err := probeDownload(ctx, client); err != nil {
		errs = append(errs, "download: "+err.Error())
	} else {
		h.DownloadBps, h.DownloadBytes = bps, n
	}
	if bps, n, err := probeUpload(ctx, client); err != nil {
		errs = append(errs, "upload: "+err.Error())
	} else {
		h.UploadBps, h.UploadBytes = bps, n
	}
	if ms, err := probeUDP(socksPort, time.Until(deadlineOf(ctx, timeout))); err != nil {
		errs = append(errs, "udp: "+err.Error())
	} else {
		h.UDPOK, h.UDPms = true, ms
	}
	h.Error = strings.Join(errs, "; ")
	return h
}

func probeTrace(ctx context.Context, client *http.Client) (ip, country string, err error) {
	resp, err := getCtx(ctx, client, healthTraceURL)
	if err != nil {
		return "", "", err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return "", "", errors.New("exit IP probe: " + resp.Status)
	}
	body, err := io.ReadAll(io.LimitReader(resp.Body, 8192))
	if err != nil {
		return "", "", err
	}
	for _, line := range strings.Split(string(body), "\n") {
		k, v, ok := strings.Cut(line, "=")
		if !ok {
			continue
		}
		switch k {
		case "ip":
			ip = strings.TrimSpace(v)
		case "loc":
			country = strings.TrimSpace(v)
		}
	}
	if ip == "" {
		return "", "", errors.New("exit IP probe: no ip in reply")
	}
	return ip, country, nil
}

func probeDownload(ctx context.Context, client *http.Client) (bps, n int64, err error) {
	start := time.Now()
	resp, err := getCtx(ctx, client, healthDownloadURL)
	if err != nil {
		return 0, 0, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return 0, 0, errors.New(resp.Status)
	}
	n, err = io.Copy(io.Discard, io.LimitReader(resp.Body, HealthDownloadBytes))
	if err != nil {
		return 0, n, err
	}
	if n < HealthDownloadBytes {
		return 0, n, fmt.Errorf("short download: %d of %d bytes", n, HealthDownloadBytes)
	}
	return bitsPerSecond(n, time.Since(start)), n, nil
}

func probeUpload(ctx context.Context, client *http.Client) (bps, n int64, err error) {
	payload := make([]byte, HealthUploadBytes)
	start := time.Now()
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, healthUploadURL, bytes.NewReader(payload))
	if err != nil {
		return 0, 0, err
	}
	req.Header.Set("Content-Type", "application/octet-stream")
	resp, err := client.Do(req)
	if err != nil {
		return 0, 0, err
	}
	defer resp.Body.Close()
	_, _ = io.Copy(io.Discard, io.LimitReader(resp.Body, 8192))
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return 0, 0, errors.New(resp.Status)
	}
	return bitsPerSecond(HealthUploadBytes, time.Since(start)), HealthUploadBytes, nil
}

func getCtx(ctx context.Context, client *http.Client, url string) (*http.Response, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, url, nil)
	if err != nil {
		return nil, err
	}
	return client.Do(req)
}

func deadlineOf(ctx context.Context, fallback time.Duration) time.Time {
	if dl, ok := ctx.Deadline(); ok {
		return dl
	}
	return time.Now().Add(fallback)
}

func bitsPerSecond(n int64, d time.Duration) int64 {
	if d <= 0 {
		return 0
	}
	return int64(float64(n*8) / d.Seconds())
}

// probeUDP sends one DNS query through a SOCKS5 UDP association and
// times the answer: proof the profile carries UDP, not just TCP.
func probeUDP(socksPort int, timeout time.Duration) (int64, error) {
	deadline := time.Now().Add(timeout)
	tcp, err := net.DialTimeout("tcp", fmt.Sprintf("127.0.0.1:%d", socksPort), timeout)
	if err != nil {
		return 0, err
	}
	defer tcp.Close()
	_ = tcp.SetDeadline(deadline)
	// Greeting: version 5, one method, no-auth.
	if _, err := tcp.Write([]byte{5, 1, 0}); err != nil {
		return 0, err
	}
	buf := make([]byte, 512)
	if _, err := io.ReadFull(tcp, buf[:2]); err != nil {
		return 0, err
	}
	if buf[0] != 5 || buf[1] != 0 {
		return 0, errors.New("socks greeting refused")
	}
	// Bind the UDP socket first and name it in the association:
	// Xray only relays packets from the associated client address.
	udp, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		return 0, err
	}
	defer udp.Close()
	_ = udp.SetDeadline(deadline)
	local := udp.LocalAddr().(*net.UDPAddr)
	assoc := []byte{5, 3, 0, 1}
	assoc = append(assoc, local.IP.To4()...)
	assoc = binary.BigEndian.AppendUint16(assoc, uint16(local.Port))
	if _, err := tcp.Write(assoc); err != nil {
		return 0, err
	}
	if _, err := io.ReadFull(tcp, buf[:4]); err != nil {
		return 0, err
	}
	if buf[1] != 0 {
		return 0, fmt.Errorf("socks udp associate refused (%d)", buf[1])
	}
	relay, err := readSocksAddr(tcp, buf[3])
	if err != nil {
		return 0, err
	}
	if relay.IP.IsUnspecified() {
		relay.IP = net.IPv4(127, 0, 0, 1)
	}
	// Rebind as a connected socket on the associated port.
	udp.Close()
	udp, err = net.DialUDP("udp", local, relay)
	if err != nil {
		return 0, err
	}
	defer udp.Close()
	_ = udp.SetDeadline(deadline)

	dest, err := net.ResolveUDPAddr("udp", healthDNSServer)
	if err != nil {
		return 0, err
	}
	packet := socksUDPPacket(dest, dnsQuery())
	start := time.Now()
	var n int
	for attempt := 0; ; attempt++ {
		if _, err := udp.Write(packet); err != nil {
			return 0, err
		}
		// One lost packet must not fail UDP: retry within the
		// overall deadline, each wait a third of what remains.
		wait := time.Until(deadline) / time.Duration(3-attempt)
		if wait <= 0 {
			return 0, errors.New("udp probe timed out")
		}
		_ = udp.SetReadDeadline(time.Now().Add(wait))
		var err error
		n, err = udp.Read(buf)
		if err == nil {
			break
		}
		if attempt >= 2 {
			return 0, err
		}
	}
	payload, err := socksUDPPayload(buf[:n])
	if err != nil {
		return 0, err
	}
	if len(payload) < 12 || payload[0] != 0x42 || payload[1] != 0x47 {
		return 0, errors.New("dns reply mismatch")
	}
	return time.Since(start).Milliseconds(), nil
}

func readSocksAddr(r io.Reader, atyp byte) (*net.UDPAddr, error) {
	switch atyp {
	case 1:
		b := make([]byte, 6)
		if _, err := io.ReadFull(r, b); err != nil {
			return nil, err
		}
		return &net.UDPAddr{IP: net.IP(b[:4]), Port: int(binary.BigEndian.Uint16(b[4:]))}, nil
	case 4:
		b := make([]byte, 18)
		if _, err := io.ReadFull(r, b); err != nil {
			return nil, err
		}
		return &net.UDPAddr{IP: net.IP(b[:16]), Port: int(binary.BigEndian.Uint16(b[16:]))}, nil
	case 3:
		var lenByte [1]byte
		if _, err := io.ReadFull(r, lenByte[:]); err != nil {
			return nil, err
		}
		b := make([]byte, int(lenByte[0])+2)
		if _, err := io.ReadFull(r, b); err != nil {
			return nil, err
		}
		host := string(b[:len(b)-2])
		port := int(binary.BigEndian.Uint16(b[len(b)-2:]))
		return net.ResolveUDPAddr("udp", net.JoinHostPort(host, strconv.Itoa(port)))
	}
	return nil, fmt.Errorf("socks address type %d", atyp)
}

func socksUDPPacket(dest *net.UDPAddr, payload []byte) []byte {
	var b bytes.Buffer
	b.Write([]byte{0, 0, 0}) // RSV + FRAG
	if ip4 := dest.IP.To4(); ip4 != nil {
		b.WriteByte(1)
		b.Write(ip4)
	} else {
		b.WriteByte(4)
		b.Write(dest.IP.To16())
	}
	_ = binary.Write(&b, binary.BigEndian, uint16(dest.Port))
	b.Write(payload)
	return b.Bytes()
}

func socksUDPPayload(packet []byte) ([]byte, error) {
	if len(packet) < 4 {
		return nil, errors.New("short socks udp packet")
	}
	rest := packet[3:]
	switch rest[0] {
	case 1:
		if len(rest) < 7 {
			return nil, errors.New("short socks udp packet")
		}
		return rest[7:], nil
	case 4:
		if len(rest) < 19 {
			return nil, errors.New("short socks udp packet")
		}
		return rest[19:], nil
	case 3:
		if len(rest) < 2 || len(rest) < 2+int(rest[1])+2 {
			return nil, errors.New("short socks udp packet")
		}
		return rest[2+int(rest[1])+2:], nil
	}
	return nil, fmt.Errorf("socks address type %d", rest[0])
}

// dnsQuery is a minimal A query for one.one.one.one, id "BG".
func dnsQuery() []byte {
	q := []byte{0x42, 0x47, 0x01, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00}
	for _, label := range []string{"one", "one", "one", "one"} {
		q = append(q, byte(len(label)))
		q = append(q, label...)
	}
	return append(q, 0, 0, 1, 0, 1)
}
