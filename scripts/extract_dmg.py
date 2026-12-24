#!/usr/bin/env python3
"""Extract a UDZO (zlib) DMG into a raw disk image — binary mish parsing."""
import struct, zlib, plistlib

DMG = "/home/z/my-project/FileFlorist-reconstructed/upload/FileFlorist-1.0.0.dmg"
OUT = "/tmp/dmg_raw.img"

data = open(DMG, "rb").read()
koly = data[-512:]
xml_off, xml_len = struct.unpack(">QQ", koly[216:232])
plist = plistlib.loads(data[xml_off : xml_off + xml_len])
blks = plist["resource-fork"]["blkx"]
print(f"{len(blks)} blkx entries")

# UDIF chunk type constants (kept for reference):
# 0=zero, 1=raw, 2=ignore(zeros), 4=adc, 5=zlib, 6=bz2, 7=lzfse, 8=lzma

chunks = []
for b in blks:
    raw = b["Data"] if isinstance(b["Data"], bytes) else b["Data"].encode()
    if raw[:4] != b"mish":
        print("skip", b.get("Name"), raw[:4])
        continue
    base, volcount = struct.unpack(">QQ", raw[8:24])  # this partition's start sector
    nchunks = struct.unpack(">I", raw[0xC8 : 0xCC])[0]
    off = 0xCC
    for i in range(nchunks):
        etype, comment, secno, seccnt, coff, clen = struct.unpack(">IIQQQQ", raw[off : off + 40])
        off += 40
        etype &= 0x7FFFFFFF
        chunks.append((base + secno, seccnt, etype, coff, clen))

print(f"{len(chunks)} chunks")
types = {}
for _, _, t, _, _ in chunks:
    types[t] = types.get(t, 0) + 1
print("chunk types:", types)

total_sectors = max(s + c for s, c, *_ in chunks if c > 0) + 1
print("total sectors:", total_sectors, "=", total_sectors * 512 // (1024 * 1024), "MB")

buf = bytearray(total_sectors * 512)
for secno, seccnt, etype, coff, clen in chunks:
    # UDIF: 0=zero, 1=raw, 2=ignore, 5=zlib, 6=bz2, 7=lzfse (high bit masked off)
    if seccnt == 0 or etype in (0, 2):
        continue
    if etype == 1:
        chunk = data[coff : coff + clen]
    elif etype == 5:
        chunk = zlib.decompress(data[coff : coff + clen])
    elif etype == 6:
        import bz2
        chunk = bz2.decompress(data[coff : coff + clen])
    elif etype == 7:
        try:
            import lzfse
            chunk = lzfse.decompress(data[coff : coff + clen])
        except ImportError:
            print("LZFSE chunk with no lzfse module; zeros left")
            continue
    else:
        print("unsupported type", etype, "sector", secno, "count", seccnt)
        continue
    start = secno * 512
    need = seccnt * 512
    buf[start : start + min(len(chunk), need)] = chunk[:need]

open(OUT, "wb").write(buf)
print("wrote", OUT, len(buf), "bytes")
