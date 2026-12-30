#!/usr/bin/env python3
"""callers.py — list every function in the original binary that contains a direct
`bl`/`b` to a given address (fast: decodes the instruction words, no capstone).

Usage: FF_REPO=<repo> python3 -I scripts/callers.py 0xTARGET [--both]
"""
import os, sys, struct, bisect
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn

b = ff_fn.Bin()
target = int(sys.argv[1], 0)
both = "--both" in sys.argv
sec = b.sections_by_name["__text"]
va, size = sec[2], sec[3]
o = b.vm2off(va)
data = b.data[o:o + size]
b.cache = ff_fn.load_cache()
# function bounds: from the symbol table (defined, address-sorted) — nearest symbol
hits = []
for i in range(0, len(data) - 4, 4):
    w = struct.unpack_from("<I", data, i)[0]
    op = w >> 26
    if op in (0x25, 0x05):            # BL / B
        imm = w & 0x3FFFFFF
        if imm & 0x2000000:
            imm -= 0x4000000
        if va + i + imm * 4 == target:
            if op == 0x05 and not both:
                continue
            hits.append(va + i)
print("%d direct call site(s) to %#x" % (len(hits), target))
last = None
for h in hits:
    r = b.sym(h)
    a, name = r[0], r[1]
    if (a, name) != last:
        print("  in %#x  %s" % (a, str(ff_fn.demangle_name(b, name))[:160]))
        last = (a, name)
    print("      at %#x" % h)
