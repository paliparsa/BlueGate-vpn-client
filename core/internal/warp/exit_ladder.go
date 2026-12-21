package warp

import (
	"context"
	"encoding/json"
	"os"
	"path/filepath"
	"time"
)

type exitAttempt struct {
	method    string
	cfg       AetherConfig
	handshake string
	detail    string
	share     float64
}

func clearEndpoints(c *AetherConfig) {
	for _, s := range []*ProtocolSettings{&c.Masque, &c.WG, &c.GoolClassic, &c.Mim, &c.Gool} {
		s.Endpoint, s.OuterEndpoint, s.InnerEndpoint = "", "", ""
	}
	c.Common.QuickReconnect = false
}

func exitAttempts(cfg AetherConfig, entitled bool) []exitAttempt {
	cc := cfg.Common.ExitLoc
	direct := cfg
	clearEndpoints(&direct)
	attempts := []exitAttempt{{method: "direct", cfg: direct, detail: "exit-direct", share: .35}}
	if entitled {
		h := cfg
		clearEndpoints(&h)
		h.Protocol = ProtocolMASQUE
		h.Masque.Transport = TransportH3
		h.Masque.Fragment = false
		h.Masque.SNI = "auto"
		h.Masque.ECH = ECHOff
		h.Masque.Opener = "auto"
		if h.Common.IPVersion == IPVersionIPv6 {
			h.Common.IPVersion = IPVersionIPv4
		}
		attempts = append(attempts, exitAttempt{method: "handshake-via", cfg: h, handshake: cc, detail: "exit-handshake", share: .45})
	}
	switch cc {
	case "NL", "GB", "FI", "US":
		n := cfg
		clearEndpoints(&n)
		n.Protocol = ProtocolGool
		n.Gool.Transport = TransportH3
		n.Gool.Fragment = false
		n.Gool.SNI = "auto"
		n.Gool.ECH = ECHOff
		n.Gool.Opener = "auto"
		n.Gool.NAT64 = cc
		attempts = append(attempts, exitAttempt{method: "nat64", cfg: n, detail: "exit-nat64", share: .20})
	}
	return attempts
}

const exitMethodFile = "exit-method.json"

func (m *SessionManager) cachedExitMethod(cc string) string {
	data, err := os.ReadFile(filepath.Join(m.dir, exitMethodFile))
	if err != nil {
		return ""
	}
	var v struct {
		Country string `json:"country"`
		Method  string `json:"method"`
		Unix    int64  `json:"unix"`
	}
	if json.Unmarshal(data, &v) != nil || v.Country != cc || time.Since(time.Unix(v.Unix, 0)) > 24*time.Hour {
		return ""
	}
	return v.Method
}

func (m *SessionManager) saveExitMethod(cc, method string) {
	if os.MkdirAll(m.dir, 0o700) != nil {
		return
	}
	data, _ := json.Marshal(map[string]any{"country": cc, "method": method, "unix": time.Now().Unix()})
	tmp := filepath.Join(m.dir, exitMethodFile+".tmp")
	if os.WriteFile(tmp, data, 0o600) == nil {
		_ = os.Rename(tmp, filepath.Join(m.dir, exitMethodFile))
	}
}

// startCandidate runs the manual-country ladder for WARP-only; every
// other route is one ordinary candidate. Saved settings are never
// mutated: variants exist only for these launches.
func (m *SessionManager) startCandidate(ctx context.Context, op *switchOperation, cfg AetherConfig, bound time.Duration) error {
	if cfg.Route != RouteWarp || cfg.Common.ExitLoc == "auto" {
		return m.startCandidateOnce(ctx, op, cfg, cfg, bound, "", "")
	}
	attempts := exitAttempts(cfg, m.entitledNow())
	if cached := m.cachedExitMethod(cfg.Common.ExitLoc); cached != "" {
		for i, a := range attempts {
			if a.method == cached && i > 0 {
				attempts = append([]exitAttempt{a}, append(attempts[:i], attempts[i+1:]...)...)
				break
			}
		}
	}
	var last error
	for _, a := range attempts {
		if ctx.Err() != nil {
			return errCancelled
		}
		if m.Status().Phase != "rolling-back" {
			m.setDetail(op, a.detail)
		}
		attemptBound := time.Duration(float64(bound) * a.share)
		if m.probeTimeout > 0 {
			attemptBound = bound
		}
		if attemptBound < 5*time.Second {
			attemptBound = 5 * time.Second
		}
		err := m.startCandidateOnce(ctx, op, a.cfg, cfg, attemptBound, a.handshake, map[bool]string{true: "", false: a.detail}[m.Status().Phase == "rolling-back"])
		if err == nil {
			m.saveExitMethod(cfg.Common.ExitLoc, a.method)
			return nil
		}
		if ctx.Err() != nil || IsCancelled(err) {
			return errCancelled
		}
		last = err
	}
	_ = last
	return &Error{Code: "exit_loc_unavailable", Msg: "the requested WARP exit country was not found on this network; try WARP + Psiphon for that country"}
}
