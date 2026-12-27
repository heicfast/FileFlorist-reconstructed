#!/usr/bin/env python3
"""Dump printable __cstring strings with addresses in a VM range.
Usage: cstr_range.py <macho> <start-hex> <end-hex>"""
import sys, struct

def load_sections(path):
    data = open(path, "rb").read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    sects = []
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == 0x19:  # LC_SEGMENT_64
            nsects = struct.unpack_from("<I", data, off+64)[0]
            so = off + 72
            for s in range(nsects):
                sn = data[so:so+16].split(b"\0")[0].decode()
                saddr, ssize, soff = struct.unpack_from("<QQI", data, so+32)
                sects.append((sn, saddr, ssize, soff))
                so += 80
        off += cmdsize
    return data, sects

def main():
    path, s, e = sys.argv[1], int(sys.argv[2], 16), int(sys.argv[3], 16)
    data, sects = load_sections(path)
    for sn, saddr, ssize, soff in sects:
        if sn != "__cstring":
            continue
        a = max(s, saddr)
        b = min(e, saddr + ssize)
        o = soff + (a - saddr)
        blob = data[o : o + (b - a)]
        for part in blob.split(b"\0"):
            pass
        # walk manually to keep addresses
        addr = a
        while addr < b:
            idx = addr - saddr
            end = blob.index(b"\0", idx) if b"\0" in blob[idx:] else b - saddr
            raw = blob[idx:end]
            if len(raw) and all(32 <= c < 127 or c > 160 for c in raw):
                try:
                    print(f"0x{addr:x}  {raw.decode('utf-8')}")
                except UnicodeDecodeError:
                    pass
            addr = saddr + end + 1

if __name__ == "__main__":
    main()
