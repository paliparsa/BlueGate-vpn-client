#!/usr/bin/env bash
# Prints a release's notes: the version's own notes from
# docs/release-notes/v<version>.md when that file exists (the version
# is read from app/pubspec.yaml, so a stale file for an older release
# is never reused), then README.md's download table as the README has
# it. Its links are releases/latest/download/<fixed name>, so the
# table on every release, old ones included, fetches the newest files.
#
#   bash scripts/release-notes.sh
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

version="$(sed -n 's/^version:[[:space:]]*\([0-9]*\.[0-9]*\.[0-9]*\).*/\1/p' "$root/app/pubspec.yaml")"
notes="$root/docs/release-notes/v$version.md"
if [ -n "$version" ] && [ -f "$notes" ]; then
  cat "$notes"
  echo
fi

echo "## Download"
echo
# The table alone, from <table> to </table>.
awk '/^<table>/ { p = 1 } p { print } /^<\/table>/ && p { exit }' "$root/README.md"
