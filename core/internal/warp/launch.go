package warp

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

// Launch is one structured engine invocation: argv only, never a shell
// string. ExitAddr is the SOCKS address that carries the final exit:
// the main bind for warp/psiphon, the psiphon bind for warp-psiphon
// (there the main bind is WARP-only and must not be used as the exit).
type Launch struct {
	Args     []string
	Env      []string
	ExitAddr string
	BindAddr string
}

// LaunchOptions are core-owned values, never user settings.
type LaunchOptions struct {
	BindAddr       string // main loopback SOCKS
	PsiphonBind    string // second loopback SOCKS (warp-psiphon)
	HelperPath     string
	ConfigPath     string // sanitized authorized config (Psiphon routes)
	ServerEntries  string // sanitized authorized entries file, optional
	StateDir       string // private engine/psiphon state dir
	CapabilityPath string // capability.json to validate at runtime
	HandshakeVia   string // manual WARP country helper region (core-owned)
}

// BuildLaunch maps normalized settings to engine argv/env. Psiphon routes
// fail closed without helper, capability, and authorized config.
func BuildLaunch(cfg AetherConfig, o LaunchOptions) (Launch, error) {
	cfg, err := cfg.Normalize()
	if err != nil {
		return Launch{}, err
	}
	if o.BindAddr == "" {
		return Launch{}, errors.New("aether launch: bind address is required")
	}
	if o.PsiphonBind != "" && o.PsiphonBind == o.BindAddr {
		return Launch{}, &Error{Code: "bind_conflict", Msg: "the WARP and Psiphon listeners cannot share a port"}
	}
	if o.HandshakeVia != "" && (!validCountry(o.HandshakeVia) || cfg.Route != RouteWarp || cfg.Common.ExitLoc != o.HandshakeVia) {
		return Launch{}, errors.New("aether launch: invalid handshake-via country")
	}
	args := []string{"--bind", o.BindAddr}
	exit := o.BindAddr
	s := cfg.Settings()
	if cfg.Route != RoutePsiphon {
		switch cfg.Protocol {
		case ProtocolMASQUE:
			args = append(args, "--masque")
		case ProtocolWG:
			args = append(args, "--wg")
		case ProtocolGoolClassic:
			args = append(args, "--gool-classic")
		case ProtocolMim:
			args = append(args, "--mim")
		case ProtocolGool:
			args = append(args, "--gool")
		}
		if s.Transport == TransportH2 {
			args = append(args, "--h2")
		} else if s.Transport == TransportH3 {
			args = append(args, "--h3")
		}
		args = append(args, "--scan", cfg.Common.Scan, "--ip", cfg.Common.IPVersion)
		if cfg.Common.Obfuscation != ObfuscationAuto {
			args = append(args, "--noize", cfg.Common.Obfuscation)
		}
		if len(cfg.Common.DNS) > 0 {
			args = append(args, "--dns", strings.Join(cfg.Common.DNS, ","))
		}
		if cfg.Common.ExitLoc != "auto" {
			args = append(args, "--exit-loc", cfg.Common.ExitLoc)
		}
		if o.HandshakeVia != "" {
			args = append(args, "--handshake-via", o.HandshakeVia)
		}
		if cfg.Common.QuickReconnect {
			args = append(args, "--quick-reconnect")
		} else {
			args = append(args, "--no-quick-reconnect")
		}
		if cfg.Common.ReconnectDelaySeconds > 0 {
			args = append(args, "--reconnect-secs", strconv.Itoa(cfg.Common.ReconnectDelaySeconds))
		}
		switch cfg.Protocol {
		case ProtocolMASQUE:
			if s.Endpoint != "" {
				if s.Transport == TransportH2 {
					args = append(args, "--h2-peer", s.Endpoint)
				} else {
					args = append(args, "--peer", s.Endpoint)
				}
			}
		case ProtocolWG:
			if s.Endpoint != "" {
				args = append(args, "--wg-peer", s.Endpoint)
			}
		case ProtocolGoolClassic:
			if s.OuterEndpoint != "" {
				args = append(args, "--wiw-outer", s.OuterEndpoint)
			}
			if s.InnerEndpoint != "" {
				args = append(args, "--wiw-inner", s.InnerEndpoint)
			}
		case ProtocolMim:
			if s.OuterEndpoint != "" {
				args = append(args, "--mim-outer", s.OuterEndpoint)
			}
			if s.InnerEndpoint != "" {
				args = append(args, "--mim-inner", s.InnerEndpoint)
			}
		case ProtocolGool:
			if s.OuterEndpoint != "" {
				args = append(args, "--peer", s.OuterEndpoint)
			}
			if s.InnerEndpoint != "" {
				args = append(args, "--gool-peer", s.InnerEndpoint)
			}
			if s.NAT64 != NAT64Auto {
				args = append(args, "--nat64", s.NAT64)
			}
		}
		if s.SNI != "" && s.SNI != "auto" {
			args = append(args, "--masque-sni", s.SNI)
		}
		if s.Fragment {
			args = append(args, "--fragment")
			if s.FragmentSize > 0 {
				args = append(args, "--fragment-size", strconv.Itoa(s.FragmentSize))
			}
			if s.FragmentDelayMs > 0 {
				args = append(args, "--fragment-delay", strconv.Itoa(s.FragmentDelayMs))
			}
		}
		if s.ECH == ECHAuto {
			args = append(args, "--ech", "auto")
		}
		if s.Transport == TransportH3 && s.Opener != "" && s.Opener != "auto" {
			args = append(args, "--opener", s.Opener)
		}
		if s.KeepaliveSeconds > 0 {
			args = append(args, "--keepalive", strconv.Itoa(s.KeepaliveSeconds))
		}
	}
	env := []string{"AETHER_TOR=off"}
	if cfg.UsesPsiphon() || o.HandshakeVia != "" {
		if o.HelperPath == "" {
			return Launch{}, &Error{Code: "psiphon_helper_missing", Msg: "the Psiphon helper is not part of this build"}
		}
		if _, err := os.Stat(o.HelperPath); err != nil {
			return Launch{}, &Error{Code: "psiphon_helper_missing", Msg: "the Psiphon helper is not part of this build"}
		}
		if o.CapabilityPath != "" {
			data, err := os.ReadFile(o.CapabilityPath)
			if err != nil {
				return Launch{}, &Error{Code: "psiphon_capability_missing", Msg: "the engine capability file is missing"}
			}
			if _, err := ParseCapability(data); err != nil {
				return Launch{}, &Error{Code: "psiphon_capability_invalid", Msg: "the engine capability file does not match the pinned contract"}
			}
		}
		if o.ConfigPath == "" {
			return Launch{}, ErrAuthorizedConfigMissing
		}
		if o.HandshakeVia != "" {
			env = append(env, "AETHER_PSIPHON=off")
		} else if cfg.Route == RoutePsiphon {
			args = append(args, "--psiphon-only")
			env = append(env, "AETHER_PSIPHON=only")
		} else {
			if o.PsiphonBind == "" {
				return Launch{}, errors.New("aether launch: psiphon bind is required for warp-psiphon")
			}
			args = append(args, "--psiphon", "--psiphon-bind", o.PsiphonBind)
			exit = o.PsiphonBind
			env = append(env, "AETHER_PSIPHON=chain")
		}
		args = append(args, "--psiphon-config", o.ConfigPath, "--psiphon-bin", o.HelperPath)
		if o.ServerEntries != "" {
			args = append(args, "--psiphon-server-entries", o.ServerEntries)
		}
		if o.StateDir != "" {
			args = append(args, "--psiphon-dir", filepath.Join(o.StateDir, "psiphon"))
		}
		if o.HandshakeVia == "" && cfg.PsiphonRegion != "auto" {
			args = append(args, "--psiphon-region", cfg.PsiphonRegion)
		}
		if o.HandshakeVia == "" && cfg.Psiphon.Connection != PsiphonAuto {
			args = append(args, "--psiphon-mode", cfg.Psiphon.Connection)
		}
		if o.HandshakeVia == "" && cfg.Psiphon.Connection != PsiphonDirect && len(cfg.Psiphon.CDNSets) > 0 {
			args = append(args, "--psiphon-cdn-sets", strings.Join(cfg.Psiphon.CDNSets, ","))
		}
		env = append(env, "AETHER_PSIPHON_READY_SECS="+strconv.Itoa(cfg.Psiphon.ReadyTimeoutSeconds))
	} else {
		env = append(env, "AETHER_PSIPHON=off")
	}
	return Launch{Args: args, Env: env, ExitAddr: exit, BindAddr: o.BindAddr}, nil
}

// Error is a stable, translatable failure; Msg never carries config values.
type Error struct {
	Code string
	Msg  string
}

func (e *Error) Error() string { return fmt.Sprintf("%s: %s", e.Code, e.Msg) }
