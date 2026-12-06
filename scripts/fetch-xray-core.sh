#!/usr/bin/env bash
# Fetch a pinned patterniha/Xray-core release binary for the BlueGate
# Xray engine mode (see docs/xray-engine.md). Not wired into the build
# yet; packages 2/3 will call this from the platform build scripts.
#
# Usage: fetch-xray-core.sh <os> <arch> <target-dir> [sha256]
#   os:   linux | windows | macos   (darwin accepted)
#   arch: amd64 | arm64 | 386 | armv7
#   sha256 (optional): expected SHA256 of the downloaded zip. When
#   omitted, the release's .dgst file is fetched and its SHA2-256 line
#   is used for verification instead.
#
# Pinned version: v26.9.27 of patterniha/Xray-core (verified to exist
# 2026-12-06; asset naming Xray-<os>-<arch>.zip verified for
# linux-64, linux-arm64-v8a, macos-64, macos-arm64-v8a; windows-64
# follows the same upstream naming but was not individually verified).
# No per-asset checksums are pinned yet: verification relies on the
# release .dgst unless a checksum argument is supplied. Pin checksums
# here before wiring into release builds.
set -euo pipefail

XRAY_VERSION="${XRAY_VERSION:-v26.9.27}"
XRAY_REPO="${XRAY_REPO:-patterniha/Xray-core}"

os="${1:?usage: fetch-xray-core.sh <os> <arch> <target-dir> [sha256]}"
arch="${2:?usage: fetch-xray-core.sh <os> <arch> <target-dir> [sha256]}"
target_dir="${3:?usage: fetch-xray-core.sh <os> <arch> <target-dir> [sha256]}"
expected_sha="${4:-}"

case "$os" in
  linux)   asset_os="linux" ;;
  windows) asset_os="windows" ;;
  macos|darwin) asset_os="macos" ;;
  *) echo "unsupported os: $os" >&2; exit 1 ;;
esac

case "$arch" in
  amd64|x86_64) asset_arch="64" ;;
  arm64|aarch64) asset_arch="arm64-v8a" ;;
  386|x86) asset_arch="32" ;;
  armv7|arm) asset_arch="arm32-v7a" ;;
  *) echo "unsupported arch: $arch" >&2; exit 1 ;;
esac

asset="Xray-${asset_os}-${asset_arch}.zip"
base_url="https://github.com/${XRAY_REPO}/releases/download/${XRAY_VERSION}"

mkdir -p "$target_dir"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

echo "Downloading ${asset} (${XRAY_REPO} ${XRAY_VERSION})"
curl -fsSL --retry 3 -o "$tmp_dir/$asset" "$base_url/$asset"

if [ -z "$expected_sha" ]; then
  # Fall back to the digest file published beside the asset.
  if curl -fsSL --retry 3 -o "$tmp_dir/$asset.dgst" "$base_url/$asset.dgst"; then
    expected_sha="$(awk -F'= ' '/SHA2-256/ {print $2}' "$tmp_dir/$asset.dgst" | tr -d ' \r')"
  fi
fi

if [ -n "$expected_sha" ]; then
  actual_sha="$(sha256sum "$tmp_dir/$asset" | awk '{print $1}')"
  if [ "$actual_sha" != "$expected_sha" ]; then
    echo "SHA256 mismatch for $asset" >&2
    echo "  expected: $expected_sha" >&2
    echo "  actual:   $actual_sha" >&2
    exit 1
  fi
  echo "SHA256 verified: $actual_sha"
else
  echo "WARNING: no checksum available for $asset; skipping verification" >&2
fi

# Extract just the core binary (and geo data when present).
unzip -o -q "$tmp_dir/$asset" -d "$tmp_dir/extract"
binary="xray"
[ "$asset_os" = "windows" ] && binary="xray.exe"
if [ ! -f "$tmp_dir/extract/$binary" ]; then
  echo "archive did not contain $binary" >&2
  exit 1
fi
install -m 0755 "$tmp_dir/extract/$binary" "$target_dir/$binary"
for geo in geoip.dat geosite.dat; do
  if [ -f "$tmp_dir/extract/$geo" ]; then
    install -m 0644 "$tmp_dir/extract/$geo" "$target_dir/$geo"
  fi
done

echo "Installed $binary to $target_dir"
