#!/usr/bin/env bash
# Builds the Linux core into dist/: bluegate-vpn-core-linux-amd64.tar.gz,
# bluegate-vpn-core-linux-arm64.tar.gz, and bluegate-vpn-core-linux-armv7.tar.gz
# (32-bit ARM routers; docs/OPENWRT.md), each a bluegate-vpn-core-linux-<arch>
# folder with the core, core/scripts/install-systemd.sh, and the license;
# install.sh (at the repository root) installs one. The amd64/arm64 folders
# also carry the WARP engine (aether), its Psiphon helper
# (pt/psiphon-tunnel-core), LICENSES/, and capability.json from
# third_party/aether/linux-<arch> (CI extracts them allowlist-only with
# pinned checksums); armv7 has no engine archive and stays core-only. The
# version is "major.minor.patch" from app/pubspec.yaml.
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

goflags="-s -w -X github.com/paliparsa/BlueGate-vpn-client/core/internal/version.Current=$version"

# Optional local build settings (scripts/build-local.sh), for a machine or a
# runner put together with its own build profile; absent, as in a plain
# checkout, this builds the ordinary public client. It sets local_tags and
# local_ldflags, which the build below uses.
local_tags=''
local_ldflags=''
if [ -f "$root/scripts/build-local.sh" ]; then
  # shellcheck source=/dev/null
  . "$root/scripts/build-local.sh"
fi
core_goflags="$goflags$local_ldflags"
# Used unquoted below on purpose: tags are comma-separated and never contain
# spaces, so this is one argument pair or nothing at all.
core_tags='-tags bluegate_server'
[ -z "$local_tags" ] || core_tags="-tags bluegate_server,$local_tags"

mkdir -p "$root/dist"
stage=''
trap 'rm -rf "$stage"' EXIT
for arch in amd64 arm64 armv7; do
  name="bluegate-vpn-core-linux-$arch"
  stage="$(mktemp -d)"
  mkdir "$stage/$name"
  (cd "$root/core" && CGO_ENABLED=0 GOOS=linux GOARCH="${arch/armv7/arm}" GOARM=7 go build -trimpath \
    $core_tags -ldflags "$core_goflags" \
    -o "$stage/$name/bluegate-vpn-core" ./cmd/bluegate-vpn-core)
  chmod 0755 "$stage/$name" "$stage/$name/bluegate-vpn-core"
  install -m 0755 "$root/core/scripts/install-systemd.sh" "$stage/$name/install-systemd.sh"
  install -m 0644 "$root/LICENSE" "$stage/$name/LICENSE"
  if [ "$arch" != armv7 ]; then
    stage_engine="$root/third_party/aether/linux-$arch"
    if [ -f "$stage_engine/aether" ] && [ -f "$stage_engine/pt/psiphon-tunnel-core" ] && [ -f "$stage_engine/capability.json" ] && [ -d "$stage_engine/LICENSES" ]; then
      install -m 0755 "$stage_engine/aether" "$stage/$name/aether"
      install -D -m 0755 "$stage_engine/pt/psiphon-tunnel-core" "$stage/$name/pt/psiphon-tunnel-core"
      install -m 0644 "$stage_engine/capability.json" "$stage/$name/capability.json"
      cp -r "$stage_engine/LICENSES" "$stage/$name/LICENSES"
    elif [ "${BLUEGATE_ALLOW_NO_WARP:-}" = 1 ]; then
      echo "No complete WARP engine/helper for $arch; continuing only because BLUEGATE_ALLOW_NO_WARP=1" >&2
    else
      echo "No complete WARP engine/helper under $stage_engine (need aether, pt/psiphon-tunnel-core, capability.json, LICENSES/); refusing a silently degraded tarball (set BLUEGATE_ALLOW_NO_WARP=1 to opt out)" >&2
      exit 1
    fi
  fi
  tar -czf "$root/dist/$name.tar.gz" -C "$stage" --owner=0 --group=0 "$name"
  # The release job and install.sh expect exactly this layout.
  contents="$(tar -tzf "$root/dist/$name.tar.gz")"
  entries="$name/bluegate-vpn-core $name/install-systemd.sh $name/LICENSE"
  if [ "$arch" != armv7 ] && [ "${BLUEGATE_ALLOW_NO_WARP:-}" != 1 ]; then
    entries="$entries $name/aether $name/pt/psiphon-tunnel-core $name/capability.json"
    case "
$contents
" in
      *"
$name/LICENSES/"*) ;;
      *) echo "dist/$name.tar.gz is missing $name/LICENSES/" >&2; exit 1 ;;
    esac
  fi
  for entry in $entries; do
    case "
$contents
" in
      *"
$entry
"*) ;;
      *) echo "dist/$name.tar.gz is missing $entry" >&2; exit 1 ;;
    esac
  done
  rm -rf "$stage"
  stage=''
  echo "Built dist/$name.tar.gz ($version)"
done
