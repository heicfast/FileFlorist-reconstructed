#!/usr/bin/env python3
"""Patch a File Florist .app copy for licence simulation.

1. Replaces the embedded Ed25519 public key constant inside the Mach-O
   (the 43-char base64URL literal, stored NUL-terminated in __TEXT) with a
   key of OUR choosing, found by exact byte search (no hardcoded offsets).
2. Rewrites FFLicenceServer in Contents/Info.plist to the local simulator.

After patching, the caller must re-codesign:
    codesign -f -s - --deep "<app>"

Usage: patch_licence.py <path-to-.app> <new-public-key-b64url-43-chars> <server-url>
"""
import plistlib
import sys


def patch_binary(path: str, old_key: str, new_key: str) -> bool:
    data = bytearray(open(path, "rb").read())
    old = old_key.encode() + b"\0"
    new = new_key.encode() + b"\0"
    if len(new) != len(old):
        raise SystemExit(f"key length mismatch: {len(new)} vs {len(old)}")
    idx = data.find(old)
    if idx < 0:
        raise SystemExit(f"public key constant not found in binary: {old_key}")
    # sanity: exactly one occurrence
    second = data.find(old, idx + 1)
    if second >= 0:
        raise SystemExit("public key constant appears twice — refusing to patch")
    data[idx:idx + len(new)] = new
    open(path, "wb").write(bytes(data))
    print(f"patched public key at file offset 0x{idx:x}: {old_key} -> {new_key}")
    return True


def patch_plist(plist_path: str, server_url: str):
    with open(plist_path, "rb") as f:
        plist = plistlib.load(f)
    old = plist.get("FFLicenceServer")
    plist["FFLicenceServer"] = server_url
    with open(plist_path, "wb") as f:
        plistlib.dump(plist, f)
    print(f"patched FFLicenceServer: {old} -> {server_url}")


def main():
    app, new_key, server = sys.argv[1], sys.argv[2], sys.argv[3]
    binary = f"{app}/Contents/MacOS/File Florist"
    # The original embedded public key (evidence: immortal literal at vm
    # 0x1006d3c30 in the original binary, Licence.publicKey getter 0x1004b36e8).
    patch_binary(binary, "XcpPpkfmE9WXAexi5_fkFkb8-6VsdudNn-iV7EkEZJ8", new_key)
    patch_plist(f"{app}/Contents/Info.plist", server)


if __name__ == "__main__":
    main()
