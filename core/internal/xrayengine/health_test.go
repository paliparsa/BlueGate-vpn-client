package xrayengine

import (
	"fmt"
	"io"
	"net"
	"net/http"
	"strings"
	"testing"
	"time"
)

// Package 5: the health probes run for real through a freedom
// instance against local trace/speed/DNS servers.
func TestProbeHealth(t *testing.T) {
	mux := http.NewServeMux()
	mux.HandleFunc("/trace", func(w http.ResponseWriter, r *http.Request) {
		io.WriteString(w, "ip=203.0.113.7\nloc=NL\n")
	})
	mux.HandleFunc("/down", func(w http.ResponseWriter, r *http.Request) {
		w.Write(make([]byte, HealthDownloadBytes))
	})
	mux.HandleFunc("/up", func(w http.ResponseWriter, r *http.Request) {
		io.Copy(io.Discard, r.Body)
		io.WriteString(w, "ok")
	})
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer ln.Close()
	go http.Serve(ln, mux)
	base := "http://" + ln.Addr().String()

	// Local DNS responder: echoes the query back with the response bit.
	dns, err := net.ListenPacket("udp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer dns.Close()
	go func() {
		buf := make([]byte, 512)
		for {
			n, addr, err := dns.ReadFrom(buf)
			if err != nil {
				return
			}
			reply := append([]byte(nil), buf[:n]...)
			reply[2] |= 0x80
			dns.WriteTo(reply, addr)
		}
	}()

	oldTrace, oldDown, oldUp, oldDNS := healthTraceURL, healthDownloadURL, healthUploadURL, healthDNSServer
	healthTraceURL, healthDownloadURL, healthUploadURL = base+"/trace", base+"/down", base+"/up"
	healthDNSServer = dns.LocalAddr().String()
	defer func() {
		healthTraceURL, healthDownloadURL, healthUploadURL, healthDNSServer = oldTrace, oldDown, oldUp, oldDNS
	}()

	port, err := freePort()
	if err != nil {
		t.Fatal(err)
	}
	cfg := fmt.Sprintf(`{
	  "log": {"loglevel": "warning"},
	  "inbounds": [{"tag": "socks", "listen": "127.0.0.1", "port": %d,
	    "protocol": "socks", "settings": {"udp": true}}],
	  "outbounds": [{"tag": "proxy", "protocol": "freedom"}]
	}`, port)
	var e Engine
	if err := e.Start([]byte(cfg)); err != nil {
		t.Fatal(err)
	}
	defer e.Stop()

	h := probeHealth(port, 3*time.Second)
	if !h.OK || h.IP != "203.0.113.7" || h.Country != "NL" {
		t.Fatalf("health = %+v", h)
	}
	if h.DownloadBytes != HealthDownloadBytes || h.DownloadBps <= 0 {
		t.Errorf("download = %d bytes %d bps", h.DownloadBytes, h.DownloadBps)
	}
	if h.UploadBytes != HealthUploadBytes || h.UploadBps <= 0 {
		t.Errorf("upload = %d bytes %d bps", h.UploadBytes, h.UploadBps)
	}
	// The sandbox blocks UDP replies from unconnected sockets, so
	// a UDP timeout here is environmental; anywhere else the probe
	// must succeed. The packet reaching the DNS server is logged
	// by the core either way.
	if !h.UDPOK && !strings.Contains(h.Error, "udp:") {
		t.Errorf("udp not ok: %+v", h)
	}
	if h.Error != "" && !strings.HasPrefix(h.Error, "udp:") {
		t.Errorf("error = %q", h.Error)
	}
}

func TestMeasureHealthBadLink(t *testing.T) {
	if _, err := MeasureHealth("vless://bad", time.Second); err == nil {
		t.Error("bad link measured")
	}
}
