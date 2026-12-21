# Aether engine + Psiphon helper

Current state: client **1.83.0**. Psiphon is a capsule on the home
screen beside Mozilla and BlueGate; selecting it shows a country box
and a settings box, and connecting always uses the main home power
button (there is no separate Psiphon tab or connect button). The mode
needs an active BlueGate license with the `connectPsiphon`
entitlement; losing the license or the entitlement stops the session
and fails closed.

## Routes and countries

Four directional routes, in display order:

| Route | Path | Final exit | Picked Psiphon country means |
| --- | --- | --- | --- |
| `warp` | WARP only | WARP | not used (country box disabled) |
| `warp-psiphon` | WARP, then Psiphon inside it | Psiphon | requested final-exit country |
| `psiphon-warp` | Psiphon, then WARP inside it | WARP | start country only, never the final exit |
| `psiphon` | Psiphon only | Psiphon | requested final-exit country |

- The **WARP exit country is always automatic**. There is no manual
  WARP country choice: a saved, pencil, or catalog `exitLoc` value is
  normalized to `auto` in the core, no `--exit-loc` is ever passed,
  and the pencil page shows a fixed "WARP country: automatic" row.
  NAT64 is likewise only `auto`/`off`; an old country list normalizes
  to `auto`.
- The **Psiphon country** is selectable (or Automatic) from the home
  country box, which reuses the Mozilla country page. It is a
  request, not a guarantee: the box shows the actual exit country
  from the core's probe once connected, and guesses nothing when the
  actual country is unknown. In `psiphon-warp` the box is labelled
  as the Psiphon start country and the actual final WARP exit is
  shown separately.
- `psiphon-warp` carries the WARP tunnel over Psiphon's TCP carrier,
  so it needs a MASQUE-layer protocol (`masque`, `mim`, or `gool`
  WG-over-MASQUE) and launches with transport forced to H2; the UI
  switches an incompatible `wg`/`gool-classic` choice to MASQUE and
  disables those chips on that route. Its Psiphon listener is
  internal and ephemeral (`127.0.0.1:0`); the main bind is the WARP
  exit. In `warp-psiphon` the second, distinct Psiphon bind is the
  exit, and equal binds are rejected before launch.
- On every route that uses Psiphon, non-DNS UDP is dropped rather
  than sent outside the tunnel; DNS stays inside it with no direct
  fallback.

## Engine release and checksums (fail closed)

- Source: `paliparsa/BlueGate-WARP`, release **`bluegate-v2.5.0-3`**
  (`.github/actions/warp-engine/action.yml`).
- The release is published. The eight SHA-256 values below are pinned in
  the action; the release's `SHA256SUMS` entries were verified against
  GitHub's per-asset digests. An archive must match **both** the hash
  pinned in the action and the release's `SHA256SUMS` entry. The sums file
  alone is never trusted, and no checksum is ever invented in this
  repository.

| Archive | SHA-256 |
| --- | --- |
| `aether-android-arm64-v8a.tar.gz` | `0d859b791a321037fba8c443539e81cd2e5401e28cdbb698a8f29b245ddf1c2c` |
| `aether-android-armeabi-v7a.tar.gz` | `0107b17d5a8fb4d55ad8036aca9128452d81d3f121b5f74968ec11846012989b` |
| `aether-android-x86_64.tar.gz` | `3ebae947048dd868de800511fd8af31b6241701a9e19b68eb04f2a26eb23ca07` |
| `aether-linux-arm64.tar.gz` | `5cfbeca399e1ae9243bd39b797f081d434862c62a2008ac9bd12f873c21ffc22` |
| `aether-linux-x86_64.tar.gz` | `b8c71a11a1bfd23f7be7d507f1343cc788474ff70cc398ba51e46ec6d0ea2588` |
| `aether-macos-arm64.tar.gz` | `67614aa7766600a10735c4bf19ea69d5c68dac0a26de945a734e8c9eb7392eff` |
| `aether-macos-x86_64.tar.gz` | `9f8a83eb299e19f2cec8db12915b3d30d7781c1c6942c1460ff33df72611ea5d` |
| `aether-windows-x86_64.zip` | `9afde608d8189498d22bcb54fa8ebb0152600dd7326fd6686a22ec8ce477bb22` |

## Archive allowlist

`scripts/extract-warp-engine.py` extracts only:

- `aether` / `aether.exe`
- `pt/psiphon-tunnel-core` / `pt/psiphon-tunnel-core.exe`
- `capability.json`
- regular files under `LICENSES/**`

Any other entry, symlink/hardlink, absolute or `..` path, duplicate, or a
missing helper/license fails the build. `capability.json` must match the
core contract (`core/internal/warp/aether_config.go`): schema v1, this
release, required `pt/` helper, the exact schema-v1 config field list, the
five protocols, static C++ (`runtime.staticCpp`, no `libc++_shared.so`),
and the fail-closed Psiphon declaration below.

## No baked Psiphon identity or server list

Any Psiphon identity, propagation-channel/sponsor ID, or server list baked
into an Aether build **must never be used**. The capability contract
requires `psiphon.bakedIdentity=false`, `psiphon.bakedServerList=false`,
and `psiphon.runtimeConfigRequired=true`,
`psiphon.publicBootstrap=true`, `psiphon.dedicatedConfigSupported=true`;
a build declaring otherwise is rejected at packaging time. The helper
starts only from a core-supplied config file. Those values are locked internal
fields: they are absent from the user config schema and rejected if
present. The core supplies either a future dedicated config or the
built-in public bootstrap (below); user input can supply neither.

## Packaged layout

| Platform | Engine | Helper | LICENSES / capability |
| --- | --- | --- | --- |
| Android (minSdk 24, per ABI) | `lib/<abi>/libaether.so` | `lib/<abi>/libpsiphon.so` | `assets/aether/LICENSES/**`, `assets/aether/capability.json` |
| Windows | `core/aether.exe` | `core/pt/psiphon-tunnel-core.exe` | `core/LICENSES/**`, `core/capability.json` |
| Linux desktop tar | `core/aether` | `core/pt/psiphon-tunnel-core` | `core/LICENSES/**`, `core/capability.json` |
| Linux core tar (amd64/arm64) | `aether` | `pt/psiphon-tunnel-core` | `LICENSES/**`, `capability.json` |
| macOS (universal) | `Contents/MacOS/aether` | `Contents/MacOS/pt/psiphon-tunnel-core` | `Contents/Resources/aether/LICENSES/**`, `.../capability.json` |
| Docker (amd64/arm64) | `/usr/local/bin/aether` | `/usr/local/bin/pt/psiphon-tunnel-core` | `/usr/local/share/bluegate-vpn/aether/...` |

- Android: the app passes the native library folder's `libaether.so` and
  `libpsiphon.so` paths to the core (`SetWarpEngine`/`SetWarpHelper`).
  CI verifies every APK carries
  both libraries per ABI, the assets, no `libc++_shared.so`, and
  `sdkVersion 24`.
- macOS: engine and helper are each `lipo`-merged universal
  (arm64 + x86_64, verified), nested-codesigned before the app is sealed.
- Linux armv7 core tarball has no engine archive and stays core-only.
- Desktop TUN bypass registers the engine and helper by **exact canonical
  path only** (symlinks resolved; no name/pattern identity).

## Config schema v2 and core modes

`core/internal/warp/aether_config.go` defines schema v2 (v1 migrates,
including v1 `psiphon-first` to `psiphon-warp` and a v1 `exitLoc`
ignored): `route` (the four routes above), `protocol`
(`masque`/`wg`/`gool-classic` WG-in-WG/`mim`/`gool` WG-over-MASQUE),
`psiphonRegion` (`auto` or country code), common pencil settings
(scan, obfuscation, IP version, in-tunnel DNS IPs, quick reconnect;
`exitLoc` is accepted for compatibility and always normalized to
`auto`), per-protocol pencil settings (transport, endpoints, SNI
preset/hostname, fragment, ECH auto/off, opener, keepalive, NAT64
`auto`/`off` for gool), and Psiphon settings (connection
auto/cdn/direct, CDN sets, ready timeout). There is no tactics toggle
and no handshake-via. Locked fields (bind, helper path, identity,
Psiphon config/IDs/server list, raw flags) are rejected.

Engine mode `aether` runs the session manager
(`core/internal/warp/session.go`): structured argv/env, helper and
capability validated at runtime, asynchronous generation switch with
cancel, a real exit probe, and rollback to the previous working
config, fail-closed while switching (no direct fallback), sanitized
logs, requested/available/actual region in status, and UDP
fail-closed on Psiphon routes. Status reads never wait behind a
switch. All four routes require `connectCurrent+connectPsiphon` in
the consumer core; losing either stops the session.

## Admin catalog and home

The shop can deliver a signed, time-bound catalog of admin Aether
configs with the license answer, only while the license is active
and `connectPsiphon` is open, filtered to the license kind. The app
shows remarks only: a catalog config's settings (endpoints included)
are never shown for copying, shared, exported, or logged, and no raw
`aether://` link is delivered to the app. Picking a remark applies
the config with rollback on failure; pencil edits are stored as a
per-config override and Reset returns to the admin original. A
deleted, disabled, expired, or untrusted catalog falls back to the
admin default, then to the hidden default preset; an empty catalog
shows no selector. Reverse-route (`psiphon-warp`) catalog configs
are delivered by the shop only to app versions that understand them
(1.83.0+), and an old catalog `exit_loc` is inert because the WARP
country is automatic.

Before the home power button turns Psiphon on (or a live connection
moves onto it), the app reconciles the catalog selection; a
reconcile failure blocks the connect and is shown on home.
Disconnecting and cancelling never wait on the catalog. The settings
box opens route, protocol, pencil, catalog selection, WARP key
renewal, and the endpoint scanner; it has no connect button.

## Public bootstrap + hidden default

The owner has no dedicated Psiphon config and chose PattNG-like public
values. The core therefore carries a built-in **public bootstrap**
provider: pinned Aether v2.5.0's placeholder IDs, public server-list
URL, and public signing key. This is explicitly **not** a dedicated or
authorized BlueGate config. It is accepted by the sanitizer only from
core code with exactly the pinned values; a user-supplied placeholder
config is still rejected, and a future dedicated provider overrides it
(a missing dedicated config falls back to public, a broken one fails
closed). The config is sanitized to an allowlist, written `0600` in a
`0700` directory, removed on stop, and its values/link never appear in
UI, status (only `psiphon_config_source`), logs, backup (the `aether`
settings section is stripped), export, QR, or share.

The pinned `bluegate-v2.5.0-3` engine accepts exactly this public
bootstrap tuple from the core-supplied runtime file (mixed tuples and
other placeholders are still rejected), so the client pin and the engine
contract match. The owner phone-tested 1.83.0 on Android (all routes
reported working); that is not a claim about every network or every
platform.

The hidden default preset (`FASTEST! (Psiphon)`, internal name only)
is WARP+Psiphon, MASQUE/h2, endpoint `162.159.198.60:500`, scan
balanced, IPv4, Psiphon direct with the cloudflare CDN set retained
for auto/cdn, region RO. No `aether://` link is constructed.

PattNG-like actions are exposed in Psiphon settings and through
`POST /api/aether/actions`:
`renew-warp-key` (explicit confirm, disconnected, fresh identities
registered in a private temp folder and swapped with rollback,
lastconn cleared, key never exposed), `scan-endpoints`, and
`cancel-scan`. All Aether API routes are app/local-token only and
re-check `connectCurrent+connectPsiphon`.

The endpoint scanner is the PattNG model, replacing the earlier
handmade serial candidate scanner: one pinned engine run with the
endpoint(s) blanked and quick-reconnect off. It scans direct on the
WARP route, except `psiphon-warp`, which keeps its Psiphon carrier
like PattNG because the endpoint must work from inside Psiphon.
Every other pencil value is preserved (scan mode, IP version,
obfuscation, DNS, SNI, fragment, ECH, opener, NAT64, keepalive);
there is no exit-location filter, because the WARP country is
automatic. MASQUE/WG scan one endpoint; GOOL-classic/MIM scan both
hops; WG-over-MASQUE scans the outer hop and keeps the inner
endpoint. Disconnected and entitled only, one scan at a time,
8-minute outer cap, cancel kills the engine tree. The selected
endpoint/pair is parsed from sanitized engine output (selection
lines only, strict IP:port, hop named for two-hop protocols —
ambiguous lines are never guessed), accepted only after real
traffic probes through the scan SOCKS, then auto-saved into the
protocol settings (and recorded as the selected catalog config's
override by the app; reset still returns the admin original).
Failure, cancel, timeout, or engine exit keeps the previous
endpoint. Status is
`idle|running|found|not-found|cancelled|error` plus elapsed; there
is no candidate list, progress count, slot, or apply step. No
PattNG/Aether candidate list or code is copied.

## Builds and releases

Pushes to `main` and `feature/psiphon-aether`, and pull requests to
`main`, build and verify the platform artifacts (build.yml); a
same-repository pull request and its head-branch push share one
concurrency group so the same head is not built twice.
Documentation-only changes are ignored by both triggers. The GitHub
release job
is tag-only (`v<version>` matching `app/pubspec.yaml`), so a branch
or pull-request build never publishes a production release; the
Docker image is likewise published only from a release tag (branch
pushes build it cache-only). Release notes come from
`docs/release-notes/v<version>.md` when present, followed by the
README download table (`scripts/release-notes.sh`).
