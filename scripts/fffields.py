#!/usr/bin/env python3
"""Dump a struct/enum/class's field NAMES and TYPES from the original binary's
reflection metadata (__swift5_fieldmd + __swift5_reflstr), in declaration order.

Usage: FF_REPO=<repo> python3 -I scripts/fffields.py <fieldNameSubstring> [...]
Prints every field descriptor whose record names contain ALL the given substrings
(e.g. `fffields.py faceCount largestFace` finds FileContent).  Each line:
  [i] name   mangled-type   (symbolic refs 0x01/0x02 resolved to <TypeName>)
A descriptor's order is the source declaration order, which also fixes a struct's
field-offset arithmetic; the mangled type is the reflection spelling (SS String,
Sb Bool, Si Int, Sd Double, Sg Optional, Say…G Array, …Sg etc.).
"""
import sys, os, re, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fffn


def main():
    q = sys.argv[1:]
    data, segs, sects, syms, dem, binds, stubmap, objcstub, md = fffn.load()
    sect = [s for s in sects if s[1] == "__swift5_fieldmd"]
    if not sect:
        print("no __swift5_fieldmd"); return
    _, _, addr, size, off = sect[0]
    blob = data[off:off + size]

    def off_of(va):
        o = fffn.vm2off(segs, va)
        return o[0] if isinstance(o, tuple) else o

    def cstr(o, maxlen=300):
        if o is None:
            return ""
        e = data.find(b"\0", o, o + maxlen)
        return data[o:e].decode("utf-8", "replace") if e > o else ""

    def read_mangled(o, limit=128):
        """A symbolic ref (0x01/0x02 + rel32) may contain NUL bytes: walk, don't strchr."""
        out = bytearray()
        k = 0
        while k < limit:
            b = data[o + k]
            if b == 0:
                break
            if b in (1, 2):
                out += data[o + k:o + k + 5]; k += 5
            else:
                out.append(b); k += 1
        return bytes(out)

    def resolve_symbolic(raw, marker_va_base):
        """Replace the first 0x01/0x02 + rel32 context-descriptor ref with <Name>."""
        for k in range(min(len(raw), 8)):
            b = raw[k]
            if b in (1, 2) and k + 5 <= len(raw):
                tgt = marker_va_base + k + 1 + struct.unpack_from("<i", raw, k + 1)[0]
                o = off_of(tgt)
                if o is None:
                    return None
                if b == 2:
                    tgt = (struct.unpack_from("<Q", data, o)[0] & 0xFFFFFFFFF) + 0x100000000
                    o = off_of(tgt)
                    if o is None:
                        return None
                # TypeContextDescriptor: Flags(4), Parent(4), Name(4, relative), Access(4), Fields(4)
                nameva = tgt + 8 + struct.unpack_from("<i", data, o + 8)[0]
                nm = cstr(off_of(nameva), 120)
                return (raw[:k] + ("<" + nm + ">").encode() + raw[k + 5:]).decode("utf-8", "replace")
        return raw.decode("utf-8", "replace")

    pos = 0
    found = []
    while pos + 16 <= len(blob):
        mangled, superclass, kind, recsize, num = struct.unpack_from("<iiHHI", blob, pos)
        if recsize < 12 or recsize > 64 or num > 1000:
            pos += 4; continue
        p = pos + 16
        records = []
        ok = True
        for i in range(num):
            if p + recsize > len(blob):
                ok = False; break
            flags = struct.unpack_from("<I", blob, p)[0]
            ty_va = addr + p + 4 + struct.unpack_from("<i", blob, p + 4)[0]   # VA of the mangled string itself
            t_off = off_of(ty_va)
            ty_raw = read_mangled(t_off) if t_off is not None else b""
            n_off = off_of(addr + p + 8 + struct.unpack_from("<i", blob, p + 8)[0])
            name = cstr(n_off, 120)
            if not name:
                ok = False; break
            shown = resolve_symbolic(ty_raw, ty_va) if ty_raw else ""
            if shown is None:
                shown = ty_raw.decode("utf-8", "replace")
            records.append((flags, name, shown))
            p += recsize
        if ok and records:
            names = [r[1] for r in records]
            if all(any(x in n for n in names) for x in q):
                found.append((addr + pos, kind, records))
        pos = p if ok else pos + 4
    for a, kind, records in found[:8]:
        print(f"field descriptor @ {a:#x} (kind {kind}): {len(records)} fields")
        for i, (flags, n, ty) in enumerate(records):
            extra = "" if flags == 0x2 else f"  flags={flags:#x}"
            print(f"  [{i:2d}] {n:26s} {ty[:80]}{extra}")


if __name__ == "__main__":
    main()
