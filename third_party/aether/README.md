# WARP engine staging

CI (`.github/actions/warp-engine`) extracts the pinned
`paliparsa/BlueGate-WARP` release `bluegate-v2.5.0-1` archives here, one
folder per platform, each holding `aether[.exe]`,
`pt/psiphon-tunnel-core[.exe]`, `LICENSES/**`, and `capability.json`.
Extraction is allowlist-only and checksum-verified against the eight
SHA-256 values pinned in the action and the release's `SHA256SUMS`
(see `docs/aether-engine.md`); any mismatch fails closed and extracts
nothing. For a local build, put the same layout here by hand (or set
`BLUEGATE_ALLOW_NO_WARP=1` where a build script offers that opt-out).
Nothing in this folder except this README is tracked.
