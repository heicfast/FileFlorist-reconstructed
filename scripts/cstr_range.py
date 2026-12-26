#!/usr/bin/env python3
"""Dump ALL strings in an address range of __cstring (with addresses)."""
import struct, sys

BIN = "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"
lo = int(sys.argv[1], 16)
hi = int(sys.argv[2], 16)

data = open(BIN, "rb").read()
ncmds = struct.unpack_from("<I", data, 16)[0]
off = 32
for _ in range(ncmds):
    cmd, cmdsize = struct.unpack_from("<II", data, off)
    if cmd == 0x19:
        segname = data[off+8:off+24].split(b"\0")[0].decode()
        nsects = struct.unpack_from("<I", data, off+64)[0]
        for s in range(nsects):
            so = off + 72 + s*80
            sect = data[so:so+16].split(b"\0")[0].decode()
            addr, size, offset = struct.unpack_from("<QQI", data, so+32)
            if segname == "__TEXT" and sect == "__cstring":
                blob = data[offset:offset+size]
                pos = 0
                while pos < len(blob):
                    end = blob.find(b"\0", pos)
                    if end < 0:
                        break
                    a = addr + pos
                    if lo <= a < hi and end - pos >= 2:
                        try:
                            t = blob[pos:end].decode("utf-8")
                        except Exception:
                            continue
                        print(f"0x{a:x}  {t!r}")
                    pos = end + 1
    off += cmdsize
