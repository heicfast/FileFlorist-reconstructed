#!/usr/bin/env python3
"""fields.py — list a nominal type's stored fields in declaration order (names + mangled types).

Usage: FF_REPO=<repo> python3 -I fields.py <descriptor address in hex>
The descriptor is the address the type metadata accessor feeds to
__swift_instantiateConcreteTypeFromMangledName / the metadata base (see ff_fn on the accessor);
for an actor/class the Fields relative pointer sits at +16 like a struct's.
"""
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn  # noqa: E402

b = ff_fn.Bin()


def off(a):
    for seg, sect, addr, size, o, flags, r1, r2 in b.sects:
        if addr and addr <= a < addr + size:
            return o + (a - addr), f"{seg}/{sect}"
    return None, None


def u32(a):
    o, _ = off(a)
    return struct.unpack_from("<i", b.data, o)[0]


def cstr(a):
    o, _ = off(a)
    e = b.data.find(b"\0", o)
    return b.data[o:e].decode("utf-8", "replace")


def main():
    desc = int(sys.argv[1], 16)
    print("type name:", cstr(desc + u32(desc + 8)))
    fields = desc + 16 + u32(desc + 16)
    n = u32(fields + 12)
    rec = fields + 16
    for i in range(n):
        r = rec + 12 * i
        m, f = u32(r + 4), u32(r + 8)
        print(f"{i:2d} {cstr(r + 8 + f) if f else '?':26} type={cstr(r + 4 + m) if m else '?'}")


if __name__ == "__main__":
    main()
