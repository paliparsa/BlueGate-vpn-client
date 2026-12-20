# Aether engine + Psiphon helper packaging (package 1)

Package 1 (client 1.71.0) packages the new engine and pins the contracts a
later package will use. It adds **no Psiphon tab, no shop entitlement, and
no new core connection mode**: nothing starts the helper yet.

## Engine release and checksums (fail closed)

- Source: `paliparsa/BlueGate-WARP`, release **`bluegate-v2.5.0-1`**
  (`.github/actions/warp-engine/action.yml`).
- **TODO before CI can pass:** when that release is published, fill every
  pinned SHA-256 in the action from its `SHA256SUMS`, verifying the sums
  against the release assets by hand once. Until then every pinned value is
  empty on purpose and the action refuses to download or extract anything,
  so no unverified engine bytes can be packaged.
- Once pinned, an archive must match **both** the hash pinned in the action
  and the release's `SHA256SUMS` entry. The sums file alone is never
  trusted, and no checksum is ever invented in this repository.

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
from an authorized, core-supplied config and must fail closed without one.
Those values are locked internal fields: they are absent from the user
config schema and rejected if present.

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

## Config schema v1 (core contract, no UI)

`core/internal/warp/aether_config.go` defines the versioned user-level
schema persisted as `aether` in `config.json`: `schemaVersion`, `protocol`
(`masque`/`wg`/`gool` (WG-in-MASQUE)/`mim`/`gool-classic` (WG-in-WG)), `transport`, `placement`,
`region`, `mode`, `scan`, `obfuscation` (with nested `noize`),
`ipVersion`, `exitLoc`, and bounded `advanced` fields. Parsing is strict:
unknown/locked fields, nulls, wrong schema version, and cross-field
dependency violations (placement per protocol, exit location only for
gool/mim, mode/scan and obfuscation/noize rules, MTU/port bounds, Psiphon
fields only for gool/mim) are rejected; omitted fields take documented
defaults. No UI edits it and no connection mode reads it yet.

## Branch builds are artifact-only

Pushes to `feature/psiphon-aether` build and verify the platform artifacts
(build.yml) and build the Docker image cache-only (docker.yml). The GitHub
release job is tag-only and the Docker edge push is main-only, so the
branch never publishes a production release or image. Workflow changes are
delivered as a zip for the user to apply, as usual.
