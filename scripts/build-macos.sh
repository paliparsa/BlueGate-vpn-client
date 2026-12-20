#!/usr/bin/env bash
# Builds the macOS app with its core into dist/BlueGate-VPN-<version>-macOS.dmg:
# "BlueGate VPN.app" (Apple silicon and Intel), with bluegate-vpn-core (the Go
# core, which the app starts with -app) and bluegate-vpn-tun (the TUN mode's
# service, which the app installs as a launchd daemon the first time the
# mode is chosen) beside the app's executable in Contents/MacOS, and a link
# to Applications to drag it to. The same app goes alone into
# dist/BlueGate-VPN-<version>-macOS.tar.gz, which the app downloads to update
# itself (core/internal/update). The version is "major.minor.patch" from
# app/pubspec.yaml.
#
# Updates must be signed (Ed25519): with a signing key
# (BLUEGATE_VPN_SIGNING_KEY, CI's secret, or the file named by
# BLUEGATE_VPN_SIGNING_KEY_FILE), the core installs only releases whose
# SHA256SUMS.txt is signed with it, an installed TUN service accepts updates
# signed with it, and Contents/Resources/bluegate-vpn-core.sig and
# bluegate-vpn-tun.sig hold the bundled executables' signatures; the TUN
# service accepts only that signed core/TUN as its client. Without one the
# app's updates are downloaded by hand, and the TUN service takes no
# updates: a newer one is installed again, with the administrator prompt.
#
# The app is signed ad hoc (no Apple Developer ID), which Apple silicon
# needs to run it at all; macOS asks once before opening a downloaded copy.
# Needs Flutter, Xcode, and Go.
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

(cd "$root/app" && flutter pub get --enforce-lockfile && flutter build macos --release --no-pub --dart-define=APP_VERSION="$version")

stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
app="$stage/BlueGate VPN.app"
[ -x "$root/app/build/macos/Build/Products/Release/BlueGate VPN.app/Contents/MacOS/BlueGate VPN" ] || {
  echo "Flutter macOS release bundle is missing its executable" >&2
  exit 1
}
cp -R "$root/app/build/macos/Build/Products/Release/BlueGate VPN.app" "$app"
# The bundle is shipped for Apple silicon and Intel alike; a
# single-architecture Flutter build must not pass as universal.
lipo "$app/Contents/MacOS/BlueGate VPN" -verify_arch arm64 x86_64

# The core and the TUN service for both processors, one file each.
for arch in arm64 amd64; do
  (cd "$root/core" && CGO_ENABLED=0 GOOS=darwin GOARCH="$arch" go build -trimpath \
    $core_tags -ldflags "$core_goflags" -o "$stage/core-$arch" ./cmd/bluegate-vpn-core)
  (cd "$root/core" && CGO_ENABLED=0 GOOS=darwin GOARCH="$arch" go build -tags with_gvisor -trimpath \
    -ldflags "$goflags" -o "$stage/tun-$arch" ./cmd/bluegate-vpn-tun)
done
core="$app/Contents/MacOS/bluegate-vpn-core"
tun="$app/Contents/MacOS/bluegate-vpn-tun"
lipo -create -output "$core" "$stage/core-arm64" "$stage/core-amd64"
lipo -create -output "$tun" "$stage/tun-arm64" "$stage/tun-amd64"
chmod 0755 "$core" "$tun"
lipo "$core" -verify_arch arm64 x86_64
lipo "$tun" -verify_arch arm64 x86_64

# The WARP engine (core/internal/warp) beside the core and its Psiphon
# helper under Contents/MacOS/pt/, each for both processors in one universal
# file, when this checkout has them: third_party/aether/macos-<arch>/aether
# and .../pt/psiphon-tunnel-core, which CI extracts there (allowlist, pinned
# checksums; .github/actions/warp-engine). The archive's LICENSES and
# capability.json go to Contents/Resources/aether/ (only code may live in
# Contents/MacOS). Without them the build has no WARP.
engine="$app/Contents/MacOS/aether"
helper="$app/Contents/MacOS/pt/psiphon-tunnel-core"
warp_complete=1
for arch in arm64 amd64; do
  for f in "aether" "pt/psiphon-tunnel-core" "capability.json"; do
    [ -f "$root/third_party/aether/macos-$arch/$f" ] || warp_complete=0
  done
  [ -d "$root/third_party/aether/macos-$arch/LICENSES" ] || warp_complete=0
done
if [ "$warp_complete" = 1 ]; then
  lipo -create -output "$engine" "$root/third_party/aether/macos-arm64/aether" "$root/third_party/aether/macos-amd64/aether"
  mkdir -p "$app/Contents/MacOS/pt"
  lipo -create -output "$helper" "$root/third_party/aether/macos-arm64/pt/psiphon-tunnel-core" "$root/third_party/aether/macos-amd64/pt/psiphon-tunnel-core"
  chmod 0755 "$engine" "$helper"
  lipo "$engine" -verify_arch arm64 x86_64
  lipo "$helper" -verify_arch arm64 x86_64
  mkdir -p "$app/Contents/Resources/aether"
  install -m 0644 "$root/third_party/aether/macos-arm64/capability.json" "$app/Contents/Resources/aether/capability.json"
  rm -rf "$app/Contents/Resources/aether/LICENSES"
  cp -r "$root/third_party/aether/macos-arm64/LICENSES" "$app/Contents/Resources/aether/LICENSES"
else
  if [ "${BLUEGATE_ALLOW_NO_WARP:-}" = 1 ]; then echo "No complete WARP engine/helper (need macos-arm64 and macos-amd64, each with aether, pt/psiphon-tunnel-core, capability.json, LICENSES/); continuing only because BLUEGATE_ALLOW_NO_WARP=1" >&2; else echo "No complete WARP engine/helper (need macos-arm64 and macos-amd64, each with aether, pt/psiphon-tunnel-core, capability.json, LICENSES/); refusing a silently degraded build (set BLUEGATE_ALLOW_NO_WARP=1 to opt out)" >&2; exit 1; fi
fi

# Links under the app's and the core's names before 1.0.9, which the update
# of those versions checks for (core/internal/update/legacy_darwin.go); they
# stay, as the bundle is sealed.
ln -s "BlueGate VPN" "$app/Contents/MacOS/Firefox VPN"
ln -s bluegate-vpn-core "$app/Contents/MacOS/firefox-vpn-core"

# The programs inside the bundle change it: sign the nested helper and
# engine first, then the core/TUN, then seal the whole app.
[ ! -f "$helper" ] || codesign --force --sign - "$helper"
[ ! -f "$engine" ] || codesign --force --sign - "$engine"
codesign --force --sign - "$core"
codesign --force --sign - "$tun"
codesign --force --deep --sign - "$app"
# The core/TUN project signatures are of their executables as codesigned,
# and go to Contents/Resources (only code may be in Contents/MacOS); the app
# is then sealed again without --deep, which leaves the executables as they are.
if [ -n "$public" ]; then
  (cd "$root/core" && go run ./tools/sign "$core" "$tun")
  mv "$core.sig" "$app/Contents/Resources/bluegate-vpn-core.sig"
  mv "$tun.sig" "$app/Contents/Resources/bluegate-vpn-tun.sig"
  signed_core="$(shasum -a 256 "$core")"
  signed_tun="$(shasum -a 256 "$tun")"
  codesign --force --sign - "$app"
  [ "$(shasum -a 256 "$core")" = "$signed_core" ] || { echo "sealing the app changed bluegate-vpn-core" >&2; exit 1; }
  [ "$(shasum -a 256 "$tun")" = "$signed_tun" ] || { echo "sealing the app changed bluegate-vpn-tun" >&2; exit 1; }
fi
codesign --verify --deep --strict "$app"

# The app alone for its updates: tar keeps the frameworks' links; without
# extended attributes or AppleDouble files (._*), which would lie in the
# bundle unsealed.
mkdir -p "$root/dist"
archive="$root/dist/BlueGate-VPN-$version-macOS.tar.gz"
COPYFILE_DISABLE=1 tar --no-mac-metadata -czf "$archive" -C "$stage" "BlueGate VPN.app"
# The update tar must carry the whole bundle: the app, both helpers,
# the WARP engine (unless explicitly opted out) and the legacy links.
listing="$(tar -tzf "$archive")"
for entry in \
  "BlueGate VPN.app/Contents/MacOS/BlueGate VPN" \
  "BlueGate VPN.app/Contents/MacOS/bluegate-vpn-core" \
  "BlueGate VPN.app/Contents/MacOS/bluegate-vpn-tun" \
  "BlueGate VPN.app/Contents/MacOS/Firefox VPN" \
  "BlueGate VPN.app/Contents/MacOS/firefox-vpn-core"; do
  printf '%s\n' "$listing" | grep -qxF "$entry" || {
    echo "macOS tar is missing $entry" >&2
    exit 1
  }
done
if [ -f "$engine" ]; then
  for entry in \
    "BlueGate VPN.app/Contents/MacOS/aether" \
    "BlueGate VPN.app/Contents/MacOS/pt/psiphon-tunnel-core" \
    "BlueGate VPN.app/Contents/Resources/aether/capability.json"; do
    printf '%s\n' "$listing" | grep -qxF "$entry" || {
      echo "macOS tar is missing $entry" >&2
      exit 1
    }
  done
  printf '%s\n' "$listing" | grep -qF "BlueGate VPN.app/Contents/Resources/aether/LICENSES/" || {
    echo "macOS tar is missing the WARP LICENSES" >&2
    exit 1
  }
fi
if [ -n "$public" ]; then
  for sig in bluegate-vpn-core.sig bluegate-vpn-tun.sig; do
    printf '%s\n' "$listing" | grep -qxF "BlueGate VPN.app/Contents/Resources/$sig" || {
      echo "macOS tar is missing $sig" >&2
      exit 1
    }
  done
fi

dmg="$stage/dmg"
mkdir "$dmg"
mv "$app" "$dmg/"
ln -s /Applications "$dmg/Applications"
out="$root/dist/BlueGate-VPN-$version-macOS.dmg"
rm -f "$out"
hdiutil create -volname "BlueGate VPN" -srcfolder "$dmg" -ov -format UDZO "$out" >/dev/null
[ -s "$out" ] && [ -s "$archive" ] || { echo "macOS DMG or tar was not created" >&2; exit 1; }
echo "Built $out ($(du -h "$out" | cut -f1)) and $archive ($(du -h "$archive" | cut -f1))"
