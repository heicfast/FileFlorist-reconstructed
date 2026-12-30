#!/bin/bash
# Install a Linux Swift toolchain for the local typecheck gate into /tmp.
# Every fresh sandbox needs this (typecheck.sh / wmo_check.sh read
# SWIFTBIN, defaulting to /tmp/tc/usr/bin or /tmp/toolchain/bin).
# Usage: scripts/toolchain_setup.sh [version] [ubuntu-tag]
set -euo pipefail
V=${1:-6.4.4}
TAG=${2:-ubuntu24.04}
DIR=$(echo "$TAG" | tr -d .)
ROOT=/tmp/swift-full
URL="https://download.swift.org/swift-${V}-release/${DIR}/swift-${V}-RELEASE/swift-${V}-RELEASE-${TAG}.tar.gz"
mkdir -p /tmp/tcdl /tmp/lib
cd /tmp/tcdl
if [ ! -x "$ROOT/usr/bin/swiftc" ]; then
    echo "downloading $URL"
    curl -sSL -o swift.tar.gz "$URL"
    mkdir -p "$ROOT" && tar -xzf swift.tar.gz -C "$ROOT" --strip-components=1
    rm -f swift.tar.gz
fi
# libncurses.so.6: swiftc links against it; take it from the Debian pool
# (apt itself has no mirror access in the sandbox).
if [ ! -e /tmp/lib/libncurses.so.6 ] && ! ls /lib/x86_64-linux-gnu/libncurses.so.6 /usr/lib/x86_64-linux-gnu/libncurses.so.6 >/dev/null 2>&1; then
    POOL=http://deb.debian.org/debian/pool/main/n/ncurses/
    # match the system's libtinfo (a newer libncurses wants a newer libtinfo)
    TV=$(strings /lib/x86_64-linux-gnu/libtinfo.so.6 | grep -o 'NCURSES6_TINFO_6\.[0-9]*' | sort -V | tail -1 | sed 's/.*_//')
    DEB=$(curl -s "$POOL" | grep -o 'libncurses6_[^"]*_amd64.deb' | sort -V | awk -v t="_$TV" '$0 ~ t' | tail -1)
    [ -z "$DEB" ] && DEB=$(curl -s "$POOL" | grep -o 'libncurses6_[^"]*_amd64.deb' | sort -V | tail -1)
    curl -sSL -o ncurses.deb "$POOL$DEB" && dpkg-deb -x ncurses.deb /tmp/nc
    cp -a /tmp/nc/usr/lib/x86_64-linux-gnu/libncurses.so.6.* /tmp/lib/
    ln -sf "$(basename "$(ls /tmp/lib/libncurses.so.6.* | sort -V | tail -1)")" /tmp/lib/libncurses.so.6
fi
mkdir -p /tmp/toolchain-pkg /tmp/tc
[ -e /tmp/toolchain-pkg/usr ] || ln -s "$ROOT/usr" /tmp/toolchain-pkg/usr
[ -e /tmp/tc/usr ] || ln -s "$ROOT/usr" /tmp/tc/usr
export LD_LIBRARY_PATH=/tmp/lib:$ROOT/usr/lib/swift/linux
"$ROOT/usr/bin/swiftc" --version
