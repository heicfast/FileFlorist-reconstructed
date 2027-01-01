#!/bin/bash
# Install a Linux Swift toolchain for the local typecheck gate into /tmp.
# Every fresh sandbox needs this (typecheck.sh / wmo_check.sh read
# SWIFTBIN, defaulting to /tmp/tc/usr/bin or /tmp/toolchain/bin).
# The sandbox disk is small and shared, and the full tarball unpacks to
# ~4 GB, so only what `swiftc -typecheck` loads is streamed straight from
# the download into ~750 MB: the three compiler binaries, the runtime
# libraries with their .swiftmodule files, the host-side compiler
# libraries and the C headers (clang resources, dispatch, os, Block).
# Usage: scripts/toolchain_setup.sh [version] [ubuntu-tag]
#        SWIFT_ROOT=/elsewhere scripts/toolchain_setup.sh   (default /tmp/swift-full)
set -euo pipefail
V=${1:-6.4.4}
TAG=${2:-ubuntu24.04}
DIR=$(echo "$TAG" | tr -d .)
ROOT=${SWIFT_ROOT:-/tmp/swift-full}
NAME="swift-${V}-RELEASE-${TAG}"
URL="https://download.swift.org/swift-${V}-release/${DIR}/swift-${V}-RELEASE/${NAME}.tar.gz"
HOSTLIBS="$ROOT/usr/lib/swift/linux:$ROOT/usr/lib/swift/host/compiler"
mkdir -p "$ROOT" /tmp/lib
if [ ! -x "$ROOT/usr/bin/swiftc" ] || [ ! -e "$ROOT/usr/lib/swift/linux/libswiftCore.so" ] || [ ! -e "$ROOT/usr/lib/swift/os/generic_unix_base.h" ]; then
    echo "streaming $URL (compiler, runtime, modules, headers only)"
    curl -sSL "$URL" | tar -xz -C "$ROOT" --strip-components=1 --wildcards --no-anchored \
        "*/usr/bin/swift" "*/usr/bin/swiftc" "*/usr/bin/swift-driver" "*/usr/bin/swift-frontend" "*/usr/bin/swift-demangle" \
        "*/usr/bin/swift-autolink-extract" "*/usr/bin/clang" "*/usr/bin/clang-2?" "*/usr/bin/lld" "*/usr/bin/ld.lld" "*/usr/bin/llvm-ar" \
        "*/usr/lib/swift/linux/*" "*/usr/lib/swift/host/*" "*/usr/lib/swift/os/*" "*/usr/lib/swift/shims/*" "*/usr/lib/swift/Block/*" \
        "*/usr/lib/swift/dispatch/*" "*/usr/lib/swift/CoreFoundation/*" "*/usr/lib/swift/_FoundationCShims/*" \
        "*/usr/lib/swift/_foundation_unicode/*" "*/usr/lib/swift/_InternalSwiftScan/*" "*/usr/lib/swift/apinotes/*" \
        "*/usr/lib/swift/clang" "*/usr/lib/clang/*" "*/usr/include/*"
    # the frontend finds the clang headers through this symlink (usr/lib/swift/clang -> ../clang/21)
    [ -e "$ROOT/usr/lib/swift/clang" ] || ln -s ../clang/21 "$ROOT/usr/lib/swift/clang"
fi
# libncurses.so.6: swiftc links against it; take it from the Debian pool
# (apt itself has no mirror access in the sandbox).
if [ ! -e /tmp/lib/libncurses.so.6 ] && ! ls /lib/x86_64-linux-gnu/libncurses.so.6 /usr/lib/x86_64-linux-gnu/libncurses.so.6 >/dev/null 2>&1; then
    POOL=http://deb.debian.org/debian/pool/main/n/ncurses/
    # match the system's libtinfo (a newer libncurses wants a newer libtinfo)
    TV=$(strings /lib/x86_64-linux-gnu/libtinfo.so.6 | grep -o 'NCURSES6_TINFO_6\.[0-9]*' | sort -V | tail -1 | sed 's/.*_//')
    DEB=$(curl -s "$POOL" | grep -o 'libncurses6_[^"]*_amd64.deb' | sort -V | awk -v t="_$TV" '$0 ~ t' | tail -1)
    [ -z "$DEB" ] && DEB=$(curl -s "$POOL" | grep -o 'libncurses6_[^"]*_amd64.deb' | sort -V | tail -1)
    mkdir -p /tmp/nc && curl -sSL -o /tmp/nc/ncurses.deb "$POOL$DEB" && dpkg-deb -x /tmp/nc/ncurses.deb /tmp/nc
    cp -a /tmp/nc/usr/lib/x86_64-linux-gnu/libncurses.so.6.* /tmp/lib/
    ln -sf "$(basename "$(ls /tmp/lib/libncurses.so.6.* | sort -V | tail -1)")" /tmp/lib/libncurses.so.6
    rm -rf /tmp/nc
fi
mkdir -p /tmp/toolchain-pkg /tmp/tc
[ -e /tmp/toolchain-pkg/usr ] || ln -s "$ROOT/usr" /tmp/toolchain-pkg/usr
[ -e /tmp/tc/usr ] || ln -s "$ROOT/usr" /tmp/tc/usr
# the gate: SWIFTBIN=$ROOT/usr/bin FF_LIBS=/tmp/lib:$HOSTLIBS bash scripts/typecheck.sh TidyCore
export LD_LIBRARY_PATH=/tmp/lib:$HOSTLIBS
"$ROOT/usr/bin/swiftc" --version
du -sh "$ROOT" | cut -f1
