#!/bin/bash
# build_axtool.sh — compile the drive harness' Accessibility helper
# (scripts/licence_sim/axtool.swift → /tmp/axtool) and say EXACTLY why it
# did not when it did not.
#
# Runs 52295857508…52371315601 built nothing: the old step piped swiftc
# through `tail -3`, so the only visible line was the trailing deprecation
# note of `activate(options:)` and the real diagnostic (printed earlier,
# with the type-check group) never reached the log — the harness fell back
# to AppleScript on every run. This script prints the whole compiler output
# and tries the two command forms in turn (imports autolink AppKit and
# ApplicationServices on macOS, so no -framework flags are needed).
#
# Usage: build_axtool.sh [output-path]   → exit 0 when the binary exists
set -u
OUT="${1:-/tmp/axtool}"
SRC="$(cd "$(dirname "$0")" && pwd)/axtool.swift"
LOG=/tmp/axtool-build.log
: > "$LOG"

try() {
  echo "--- swiftc $*" >> "$LOG"
  "$@" >> "$LOG" 2>&1
  rc=$?
  echo "--- exit $rc" >> "$LOG"
  [ $rc -eq 0 ] && [ -x "$OUT" ]
}

if try swiftc -O -swift-version 5 "$SRC" -o "$OUT"; then :;
elif try xcrun swiftc -O -swift-version 5 -sdk "$(xcrun --show-sdk-path)" "$SRC" -o "$OUT"; then :;
else
  echo "axtool build FAILED — full compiler output:"
  cat "$LOG"
  exit 1
fi
echo "axtool built: $(ls -la "$OUT")"
