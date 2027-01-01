#!/bin/bash
# Builds the Linux naming harness (scripts/local_harness/HarnessMain.swift)
# around the Linux-transformed TidyCore copy and runs it.
#   bash scripts/local_harness.sh <folder or file>...
# The transformed copy is what scripts/typecheck.sh TidyCore leaves in
# /tmp/tc/TidyCore; run that first after editing Sources/TidyCore (or pass
# REFRESH=1 to run it here). Stub modules are compiled to objects once in
# /tmp/hbuild and relinked when their source changes.
set -u
export LD_LIBRARY_PATH=${FF_LIBS:-/tmp/lib:/tmp/tc/usr/lib/swift/linux:/tmp/tc/usr/lib/swift/host/compiler}
SWIFT=${SWIFTBIN:-$( [ -x /tmp/tc/usr/bin/swiftc ] && echo /tmp/tc/usr/bin || echo /tmp/toolchain/bin )}
[ -x "$SWIFT/swiftc" ] || { echo "NO TOOLCHAIN at $SWIFT — run scripts/toolchain_setup.sh"; exit 2; }
export PATH="$(dirname "$SWIFT"):$PATH"  # the link step needs swift-autolink-extract beside swiftc
REPO=$(cd "$(dirname "$0")/.." && pwd)
STUBS="$REPO/stubs"; BUILD=/tmp/stubbuild; HB=/tmp/hbuild
if [ ! -d /tmp/tc/TidyCore ] || [ "${REFRESH:-0}" = 1 ]; then
  bash "$REPO/scripts/typecheck.sh" TidyCore | tail -2
fi
mkdir -p "$HB"
OBJS=()
for d in "$STUBS"/*/; do
  M=$(basename "$d")
  if [ ! -f "$HB/$M.o" ] || [ "$d/module.swift" -nt "$HB/$M.o" ]; then
    "$SWIFT/swiftc" -emit-object -parse-as-library -module-name "$M" -swift-version 5 -I "$BUILD" -o "$HB/$M.o" "$d/module.swift" 2>/dev/null || echo "stub object failed: $M"
  fi
  [ -f "$HB/$M.o" ] && OBJS+=("$HB/$M.o")
done
"$SWIFT/swiftc" -emit-executable -module-name TidyCore -parse-as-library -swift-version 5 -enable-bare-slash-regex \
  -I "$BUILD" -o /tmp/ff-harness "$REPO/scripts/local_harness/HarnessMain.swift" /tmp/tc/TidyCore/*.swift "${OBJS[@]}" > /tmp/harness_build.log 2>&1
if [ $? -ne 0 ]; then grep -c ": error:" /tmp/harness_build.log; grep ": error:" /tmp/harness_build.log | head -${N:-20}; exit 1; fi
/tmp/ff-harness "$@"
