#!/usr/bin/env bash
# Builds the Linux desktop app with its core, for this machine's processor
# (amd64 or arm64), into dist/BlueGate-VPN-<version>-Linux-<arch>.tar.gz: a
# bluegate-vpn folder with bluegate-vpn (the Flutter app), core/bluegate-vpn-core
# (the Go core, which the app starts with -app), core/bluegate-vpn-tun (the
# TUN mode's service, which the app installs as a systemd service the first
# time the mode is chosen), and Flutter's lib/ and data/. "install.sh
# desktop" installs it for the current user. The version is
# "major.minor.patch" from app/pubspec.yaml.
#
# Updates must be signed (Ed25519): with a signing key
# (BLUEGATE_VPN_SIGNING_KEY, CI's secret, or the file named by
# BLUEGATE_VPN_SIGNING_KEY_FILE), the core installs only releases whose
# SHA256SUMS.txt is signed with it, an installed TUN service accepts updates
# signed with it, and core/bluegate-vpn-core.sig and
# core/bluegate-vpn-tun.sig are written beside them; the TUN service accepts
# only that signed core/TUN as its client. Without one the app's updates are
# downloaded by hand, and the TUN service takes no updates: a newer one is
# installed again, with the administrator prompt.
#
# Needs Flutter, GTK 3 headers, clang, cmake, ninja, and pkg-config
# (Ubuntu: clang cmake ninja-build pkg-config libgtk-3-dev), and Go (for
# the TUN service, and for the core unless CORE names a bluegate-vpn-core
# built for this processor).
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# The icons are base64 text in the repository (app/tool/icons); decode
# them to the binary files before packaging (stdlib Python only).
if command -v python3 >/dev/null 2>&1; then
  python3 "$root/app/tool/decode_icons.py"
elif command -v python >/dev/null 2>&1; then
  python "$root/app/tool/decode_icons.py"
else
  echo "Python is required to decode the app icons" >&2
  exit 1
fi

version="$(sed -n 's/^version:[[:space:]]*\([0-9]*\.[0-9]*\.[0-9]*\).*/\1/p' "$root/app/pubspec.yaml")"
[ -n "$version" ] || { echo "no version in app/pubspec.yaml" >&2; exit 1; }
# Flutter's name for the processor, and Go's (also the file's).
case "$(uname -m)" in
  x86_64 | amd64) flutter_arch=x64 arch=amd64 ;;
  aarch64 | arm64) flutter_arch=arm64 arch=arm64 ;;
  *) echo "no Flutter build for $(uname -m)" >&2; exit 1 ;;
esac
module=github.com/paliparsa/BlueGate-vpn-client/core

public=""
if [ -n "${BLUEGATE_VPN_SIGNING_KEY:-}${BLUEGATE_VPN_SIGNING_KEY_FILE:-}" ]; then
  public="$(cd "$root/core" && go run ./tools/sign -public)"
else
  echo "warning: no signing key (BLUEGATE_VPN_SIGNING_KEY or BLUEGATE_VPN_SIGNING_KEY_FILE): this build installs no updates" >&2
fi
goflags="-s -w -X $module/internal/version.Current=$version"
[ -z "$public" ] || goflags="$goflags -X $module/internal/signing.Key=$public"

# Optional local build settings (scripts/build-local.sh), for a machine or a
# runner put together with its own build profile; absent, as in a plain
# checkout, this builds the ordinary public client. It sets local_tags and
# local_ldflags, which the core's build below uses. The TUN service does
# not use the seam, so its own build keeps the plain goflags.
local_tags=''
local_ldflags=''
if [ -f "$root/scripts/build-local.sh" ]; then
  # shellcheck source=/dev/null
  . "$root/scripts/build-local.sh"
fi
core_goflags="$goflags$local_ldflags"
# Used unquoted below on purpose: tags are comma-separated and never contain
# spaces, so this is one argument pair or nothing at all.
core_tags=''
[ -z "$local_tags" ] || core_tags="-tags $local_tags"

(cd "$root/app" && flutter pub get --enforce-lockfile && flutter build linux --release --no-pub --dart-define=APP_VERSION="$version")

bundle="$root/app/build/linux/$flutter_arch/release/bundle"
[ -x "$bundle/bluegate-vpn" ] || { echo "Flutter bundle missing or not executable: $bundle/bluegate-vpn" >&2; exit 1; }
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
app="$stage/bluegate-vpn"
cp -r "$bundle" "$app"
if [ -n "${CORE:-}" ]; then
  install -D -m 0755 "$CORE" "$app/core/bluegate-vpn-core"
  if [ -n "$public" ]; then
    # Never sign an externally supplied core with the release key here; it
    # must already carry a signature by that key.
    [ -f "$CORE.sig" ] || { echo "prebuilt CORE has no signature: $CORE.sig" >&2; exit 1; }
    install -m 0644 "$CORE.sig" "$app/core/bluegate-vpn-core.sig"
  fi
else
  (cd "$root/core" && CGO_ENABLED=0 GOOS=linux GOARCH="$arch" go build -trimpath \
    $core_tags -ldflags "$core_goflags" -o "$app/core/bluegate-vpn-core" ./cmd/bluegate-vpn-core)
fi
(cd "$root/core" && CGO_ENABLED=0 GOOS=linux GOARCH="$arch" go build -tags with_gvisor -trimpath \
  -ldflags "$goflags" -o "$app/core/bluegate-vpn-tun" ./cmd/bluegate-vpn-tun)
if [ -n "$public" ]; then
  if [ -z "${CORE:-}" ]; then
    (cd "$root/core" && go run ./tools/sign "$app/core/bluegate-vpn-core")
  fi
  (cd "$root/core" && go run ./tools/sign "$app/core/bluegate-vpn-tun")
fi
# The WARP engine (core/internal/warp) and its Psiphon helper, when this
# checkout has them: third_party/aether/linux-<arch>/aether and
# .../pt/psiphon-tunnel-core, which CI extracts there (allowlist, pinned
# checksums; .github/actions/warp-engine). They ship as core/aether and
# core/pt/psiphon-tunnel-core, with LICENSES/ and capability.json beside
# the engine. Without them the build has no WARP.
stage_engine="$root/third_party/aether/linux-$arch"
engine="$stage_engine/aether"
helper="$stage_engine/pt/psiphon-tunnel-core"
if [ -f "$engine" ] && [ -f "$helper" ] && [ -f "$stage_engine/capability.json" ] && [ -d "$stage_engine/LICENSES" ]; then
  install -m 0755 "$engine" "$app/core/aether"
  install -D -m 0755 "$helper" "$app/core/pt/psiphon-tunnel-core"
  install -m 0644 "$stage_engine/capability.json" "$app/core/capability.json"
  rm -rf "$app/core/LICENSES"
  cp -r "$stage_engine/LICENSES" "$app/core/LICENSES"
else
  if [ "${BLUEGATE_ALLOW_NO_WARP:-}" = 1 ]; then echo "No complete WARP engine/helper; continuing only because BLUEGATE_ALLOW_NO_WARP=1" >&2; else echo "No complete WARP engine/helper under $stage_engine (need aether, pt/psiphon-tunnel-core, capability.json, LICENSES/); refusing a silently degraded build (set BLUEGATE_ALLOW_NO_WARP=1 to opt out)" >&2; exit 1; fi
fi
install -m 0644 "$root/LICENSE" "$app/LICENSE"
# Links under the app's and the core's names before 1.0.9, which the update
# of those versions checks for and starts; the app removes them
# (core/internal/update/legacy_linux.go).
ln -s bluegate-vpn "$app/firefox-vpn"
ln -s bluegate-vpn-core "$app/core/firefox-vpn-core"
chmod 0755 "$app" "$app/core" "$app/bluegate-vpn" "$app/core/bluegate-vpn-core" "$app/core/bluegate-vpn-tun"
for entry in bluegate-vpn core/bluegate-vpn-core core/bluegate-vpn-tun; do
  [ -x "$app/$entry" ] || { echo "packaged file missing or not executable: $entry" >&2; exit 1; }
done
[ -L "$app/firefox-vpn" ] && [ -L "$app/core/firefox-vpn-core" ] || { echo "legacy symlinks missing" >&2; exit 1; }
if [ "${BLUEGATE_ALLOW_NO_WARP:-}" != 1 ]; then
  [ -x "$app/core/aether" ] || { echo "packaged WARP engine missing or not executable" >&2; exit 1; }
  [ -x "$app/core/pt/psiphon-tunnel-core" ] || { echo "packaged Psiphon helper missing or not executable" >&2; exit 1; }
  [ -s "$app/core/capability.json" ] || { echo "packaged capability.json missing" >&2; exit 1; }
  [ -n "$(find "$app/core/LICENSES" -type f -print -quit 2>/dev/null)" ] || { echo "packaged LICENSES missing" >&2; exit 1; }
fi

mkdir -p "$root/dist"
out="$root/dist/BlueGate-VPN-$version-Linux-$arch.tar.gz"
tar -czf "$out" -C "$stage" --owner=0 --group=0 bluegate-vpn
echo "Built $out ($(du -h "$out" | cut -f1))"
