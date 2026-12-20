# Aether engine + Psiphon helper (packages 1-3)

Package 1 (client 1.71.0) packages the new engine and pins the contracts a
later package will use. It adds **no Psiphon tab, no shop entitlement, and
no new core connection mode**: nothing starts the helper yet.

## Engine release and checksums (fail closed)

- Source: `paliparsa/BlueGate-WARP`, release **`bluegate-v2.5.0-1`**
  (`.github/actions/warp-engine/action.yml`).
- The release is published. The eight SHA-256 values below are pinned in
  the action; the release's `SHA256SUMS` entries were verified against
  GitHub's per-asset digests. An archive must match **both** the hash
  pinned in the action and the release's `SHA256SUMS` entry. The sums file
  alone is never trusted, and no checksum is ever invented in this
  repository.

| Archive | SHA-256 |
| --- | --- |
| `aether-android-arm64-v8a.tar.gz` | `08e8d90ef1c036f40d4940f94bd522e5f1b1bfb2788293b9680438768bfc5167` |
| `aether-android-armeabi-v7a.tar.gz` | `96765d8bff0cd628e632cc285b0d8c5305c3c96ecbd55105bfe6269e84986d0a` |
| `aether-android-x86_64.tar.gz` | `551be917b5172bba85162cceba14c9c02b782a363c4d39c4d3ca853eb5254de1` |
| `aether-linux-arm64.tar.gz` | `ac188cdfc912f738d74f454386d7a3774b526ddf431c252805d7e93c49d47baa` |
| `aether-linux-x86_64.tar.gz` | `f4dfc8a9c3e0b29f1c625e8ae4170e787b27c301990e088560a2f88352df0996` |
| `aether-macos-arm64.tar.gz` | `7b2b19e57a389e5c04381e055c84b7837d0457ad9f5179533f4c66769d1e43e1` |
| `aether-macos-x86_64.tar.gz` | `b1099c50c6deccd8d084bfd0bc072c75548de4ef8de2d2f4b574c2ce5d778957` |
| `aether-windows-x86_64.zip` | `1954b022b131758112c0beacdd88fb442fc9708b15b50c3f69cf281cd24d1914` |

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
and `psiphon.authorizedConfigRequired=true`; a build declaring otherwise
is rejected at packaging time. A later package may start the helper only
from a core-supplied config file. Those values are locked internal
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
  `libpsiphon.so` paths to the core (`SetWarpEngine`/`SetWarpHelper`);
  package 1 only records the helper path. CI verifies every APK carries
  both libraries per ABI, the assets, no `libc++_shared.so`, and
  `sdkVersion 24`.
- macOS: engine and helper are each `lipo`-merged universal
  (arm64 + x86_64, verified), nested-codesigned before the app is sealed.
- Linux armv7 core tarball has no engine archive and stays core-only.
- Desktop TUN bypass registers the engine and helper by **exact canonical
  path only** (symlinks resolved; no name/pattern identity).

## Config schema v2 and core modes (package 2, client 1.72.0)

`core/internal/warp/aether_config.go` defines schema v2 (v1 migrates):
`route` (`warp`/`psiphon`/`warp-psiphon`; Psiphon-first is not offered),
`protocol` (`masque`/`wg`/`gool-classic` WG-in-WG/`mim`/`gool`
WG-over-MASQUE), `psiphonRegion` (`auto` or country code), common pencil
settings (scan, obfuscation, IP version, in-tunnel DNS IPs, WARP exit
filter, quick reconnect), per-protocol pencil settings (transport,
endpoints, SNI preset/hostname, fragment, ECH auto/off, opener, keepalive,
NAT64 for gool), and Psiphon settings (connection auto/cdn/direct, CDN
sets, ready timeout). There is no tactics toggle and no handshake-via:
the pinned engine has no such independent switches. Locked fields (bind,
helper path, identity, Psiphon config/IDs/server list, raw flags) are
rejected.

Engine mode `aether` runs the session manager
(`core/internal/warp/session.go`): structured argv/env, helper and
capability validated at runtime, generation switch with a real exit
probe and rollback to the previous working config, fail-closed while
switching (no direct fallback), sanitized logs, available/actual exit
region in status, and UDP fail-closed on Psiphon routes (only DNS, via
DoH through the tunnel). All three routes require the `connectPsiphon`
entitlement in the consumer core; losing it stops the session.

## Public bootstrap + hidden default (package 3, client 1.73.0)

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

Known engine limitation: the pinned `bluegate-v2.5.0-1` engine rejects
all-`F` placeholder IDs at runtime, so real Psiphon connection needs a
new BlueGate-WARP engine release whose patch accepts exactly this
public bootstrap from the core-supplied file. Client code alone cannot
make the pinned binary connect.

The hidden default preset (`FASTEST! (Psiphon)`, internal name only)
is WARP+Psiphon, MASQUE/h2, endpoint `162.159.198.60:500`, scan
balanced, IPv4, Psiphon direct with the cloudflare CDN set retained
for auto/cdn, region RO. No `aether://` link is constructed.

PattNG-like actions are core/API/Dart contract only in this package
(no visible tab yet): `POST /api/aether/actions` with
`renew-warp-key` (explicit confirm, disconnected, fresh identities
registered in a private temp folder and swapped with rollback,
lastconn cleared, key never exposed), `scan-endpoints` (bounded,
cancellable, serial real-traffic verification per candidate, ranked
results/progress in status), `cancel-scan`, and `apply-endpoint`
(successful scan results only, into pencil settings). All Aether API
routes are app/local-token only and re-check
`connectCurrent+connectPsiphon`.

## Branch builds are artifact-only

Pushes to `feature/psiphon-aether` build and verify the platform artifacts
(build.yml) and build the Docker image cache-only (docker.yml). The GitHub
release job is tag-only and the Docker edge push is main-only, so the
branch never publishes a production release or image. Workflow changes are
delivered as a zip for the user to apply, as usual.
