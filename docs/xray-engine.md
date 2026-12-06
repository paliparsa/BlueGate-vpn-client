# Xray engine mode — architecture

BlueGate VPN gains a second connection engine beside the existing
Mozilla/Firefox-account mode: an Xray engine with the same feature set
users know from PattNG (Android) and PattN (Windows/Linux/macOS) —
VLESS/VMess/Trojan/Shadowsocks profiles, subscriptions, and the
patterniha extras (plaintext VLESS/Trojan, `cipherSuites`, unsafe
fingerprint).

We do **not** copy PattNG/PattN code (GPL-3.0, and Kotlin/C# besides).
The profile system is our own implementation
(`core/internal/xrayprofile`); the engine binary is Xray-core
(MPL-2.0), using the **patterniha/Xray-core** fork build because it
carries the extras above. Pinned version and fetching:
`scripts/fetch-xray-core.sh` (currently v26.9.27).

## Package plan

1. **Foundations (v1.7.0, this package)** — profile model, share-link
   and subscription parsing, link serialization, deterministic Xray
   JSON config builder, core fetch script. No UI, no engine execution.
2. **Android engine (v1.8.0, done)** — Xray-core embedded as a Go
   dependency of the existing gomobile core library (no separate AAR):
   `core/internal/xrayengine` runs it in-process, `core/mobile` exposes
   start/stop/stats/delay, and `CoreService` drives it through the
   existing `VpnService`/TUN (hev-socks5-tunnel → socks inbound
   127.0.0.1:10808). Outbound sockets are protected via Xray's dialer
   controller calling `VpnService.protect` (the app is also excluded
   from its own VPN, as the Mozilla core already relies on). The fork is
   pinned by a `replace` to the patterniha v26.9.27 commit, since its
   tag is not a valid module version; the module path stays
   `github.com/xtls/xray-core`. Android uses global routing for now, so
   no geoip/geosite files are needed. Per-app bypass reuses the current
   plumbing; the profiles UI is package 4.
3. **Desktop engine (v1.9.0, done)** — Xray runs in-process inside the
   existing Go core service (same embedded engine as Android, no
   separate binary): `engine.mode` in config.json selects Mozilla or
   Xray, `POST /api/engine` sets the mode and the profile link (stored
   in the private config, never read back), `POST /api/engine/delay`
   measures a profile, and `GET /api/status` reports `engine` with the
   profile and its traffic. The routed opener dials through Xray's
   loopback socks inbound, so the local listener, TUN mode, system
   proxy, routing rules, and DNS answering work as for Mozilla; names
   resolve at Xray/the server, port-53 DNS is answered over HTTPS
   through the tunnel, and UDP to every port is carried (QUIC keeps to
   `tun.quic`). No Mozilla account is needed in Xray mode.
4. **Profiles UI (v1.10.0, done)** — profiles and subscriptions live in
   `xray-profiles.json` in the data folder (owner-only where the
   platform has file modes): add links (one per line), add/update an
   https subscription (base64 or plain, selection follows its link),
   delete, copy, search, per-profile and test-all delay. The home page
   and the profiles page carry the Mozilla ⇄ BlueGate mode switch; the
   power button drives the chosen engine (desktop through
   `POST /api/engine` + power, Android through the VPN service, asking
   for the VPN permission on first BlueGate start), and a running
   connection moves when the mode or the selected profile changes.
   QR import and sorting are left for package 6.
5. **BlueGate license (v1.11.0, done)** — activation code issued by
   the BlueGateShop bot; the app activates against the shop API
   (`kBlueGateShopBaseUrl` in `app/lib/core/license.dart`), imports
   the returned configs as a managed BlueGate group in the profiles
   store (not hand-editable), shows plan/quota/expiry/devices, and
   refreshes on start and on demand. The device id and token persist
   in `xray-profiles.json` beside the links; entitlement errors keep
   the last configs marked inactive; deactivation frees the slot
   best-effort and forgets the license locally.
6. **Patt extras (v1.12.0, done)** — routing mode (global /
   bypass-LAN / bypass-China-Iran), remote DNS (IP, hostname, or
   https DoH), sniffing and mux toggles, QR import by camera on
   Android (Camera2 + ZXing core; no MLKit/CameraX) and QR display
   for manual profiles only (never license configs; pure-Dart `qr`
   package), sort by name/delay, subscription auto-update
   (off/6h/12h/24h, checked on start and when profiles open).
   Settings persist in `xray-profiles.json`, reach the desktop core
   through `POST /api/engine` (stored in config.json `engine.*`) and
   Android as an options JSON through the channel into the gomobile
   `StartXrayWithOptions`; changing them re-applies live.
   **No geo data**: nothing in CI fetches geoip.dat/geosite.dat and
   the Android library could not carry them beside the core, so
   routing rules are explicit — private/LAN CIDRs spelled out, and
   bypass-China-Iran by domain (`domain:ir`, `domain:cn`, plus large
   CN/IR services on other TLDs). Raw CN/IR IPs without a name are
   not covered.
7. **Hardening & release (v1.13.0)** — DNS/IP leak tests, reconnect,
   core updates, all-platform QA, license notices, release.

## Config flow

```
share link / subscription ──► xrayprofile.ParseLink / ParseSubscription
                            ──► Profile (stored by the app, pkg 4/5)
                            ──► xrayprofile.BuildConfig(profile, options)
                            ──► Xray JSON (socks/http inbounds on loopback,
                                proxy/direct/block outbounds, routing)
                            ──► engine (embedded in the Go core, both)
```

The generated config exposes a loopback socks inbound (default
`127.0.0.1:10808`, optional http inbound) so the existing TUN stack
forwards into it unchanged. Stats are enabled (`stats` + `policy`)
so the UI can read per-outbound counters from the core API in later
packages.

Routing modes: `global`, `bypass-lan` (explicit private CIDRs
direct), and `bypass-cn-ir` (explicit domain rules + private CIDRs;
no geoip/geosite files, see package 6 above).

## Licensing notes

- Xray-core is MPL-2.0; shipping the unmodified binary/AAR with its
  license notice is fine. The patterniha fork is the same license.
- PattNG/PattN are GPL-3.0 — no code, assets or text are taken from
  them; only the feature set is reimplemented.
- Selling subscriptions/license codes is unaffected: servers, configs
  and the bot remain ours.

## Size note

The core adds roughly 15–30 MB per platform package (zip ~15 MB,
extracted binary larger; Android AAR similar). No geo data files are bundled (explicit rules instead).
