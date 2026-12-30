#!/bin/bash
# Whole-module (WMO) emit-module check for all modules — mirrors what the
# macOS CI actually does (swift build compiles whole-module in release and
# debug by default on CI). Catches "return from initializer without
# initializing all stored properties" + @escaping closure captures that
# per-file -typecheck misses.
# Usage: ./scripts/wmo_check.sh
set -u
export LD_LIBRARY_PATH=${FF_LIBS:-/tmp/lib:/tmp/tc/usr/lib/swift/linux:/tmp/tc/usr/lib/swift/host/compiler}
SWIFT=${SWIFTBIN:-/tmp/tc/usr/bin}
REPO=$(cd "$(dirname "$0")/.." && pwd)
STUBS="$REPO/stubs"
BUILD=/tmp/stubbuild

# 1. build all stubs (two passes)
cd "$STUBS"
for pass in 1 2; do
for d in */; do
  M="${d%/}"
  "$SWIFT/swiftc" -emit-module -module-name "$M" -swift-version 5 \
    -I "$BUILD" -o "$BUILD/$M.swiftmodule" "$STUBS/$M/module.swift" 2>"$BUILD/$M.err" || true
done
done

# 2. in-repo dependency modules
declare -A DEPS=( [Tidy]="TidyCore FloristWidgetFace" [FloristWidgets]="FloristWidgetFace" [FloristBadges]="" [FloristReader]="" [FloristWidgetFace]="" [TidyCore]="" )
for MOD in TidyCore FloristWidgetFace FloristWidgets FloristBadges FloristReader Tidy; do
  TC="/tmp/tc/$MOD"
  rm -rf "$TC"; mkdir -p "$TC"
  "$REPO/scripts/typecheck.sh" "$MOD" >/dev/null 2>&1 || true   # copies + transforms
done

# 3. WMO emit-module for each module in dependency order
for MOD in TidyCore FloristWidgetFace FloristWidgets FloristBadges FloristReader Tidy; do
  OUT="$BUILD/${MOD}_wmo.swiftmodule"
  ERRS=$("$SWIFT/swiftc" -emit-module -module-name "$MOD" -swift-version 5 \
    -I "$BUILD" -o "$OUT" /tmp/tc/$MOD/*.swift 2>&1 | grep -c "error:")
  if [ "$ERRS" -gt 0 ]; then
    echo "WMO FAIL: $MOD ($ERRS errors)"
    "$SWIFT/swiftc" -emit-module -module-name "$MOD" -swift-version 5 \
      -I "$BUILD" -o "$OUT" /tmp/tc/$MOD/*.swift 2>&1 | grep "error:" | sort -u | head -5
  else
    echo "WMO OK: $MOD"
  fi
done
