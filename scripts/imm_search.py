#!/usr/bin/env python3
"""imm_search.py — functions whose code contains an immediate (mov/movz/movk/cmp/add/sub...) equal to a value.

Usage: FF_REPO=<repo> python3 -I scripts/imm_search.py <value> [more values...]
"""
import os, sys, struct, capstone
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402
b = ff_fn.Bin(); b.cache = ff_fn.load_cache()
vals = {int(a, 0) for a in sys.argv[1:]}
d = b.data
off = 32
text = None
for _ in range(struct.unpack_from("<I", d, 16)[0]):
    cmd, cmdsize = struct.unpack_from("<II", d, off)
    if cmd == 0x19:
        nsects = struct.unpack_from("<I", d, off + 64)[0]
        for s in range(nsects):
            so = off + 72 + 80 * s
            if d[so + 16:so + 32].split(b"\0")[0] == b"__TEXT" and d[so:so + 16].split(b"\0")[0] == b"__text":
                text = struct.unpack_from("<QQI", d, so + 32)
    off += cmdsize
addr0, size, fileoff = text
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
md.detail = True
A = capstone.arm64
ranges = []
g = ff_fn.debug_map(b)
for (mod, f), fns in g.items():
    for x in fns:
        if x.get("stab") == "FUN" and x["size"]:
            ranges.append((x["addr"], x["addr"] + x["size"], f"{x['name'][:120]} [{mod}/{f}]"))
ranges.sort()
import bisect
starts = [r[0] for r in ranges]
code = d[fileoff:fileoff + size]
hits = {}
for ins in md.disasm(code, addr0):
    for o in ins.operands:
        if o.type == A.ARM64_OP_IMM:
            v = o.imm & 0xFFFFFFFFFFFFFFFF
            if v in vals or o.imm in vals:
                i = bisect.bisect_right(starts, ins.address) - 1
                fn = ranges[i][2] if 0 <= i < len(ranges) and ranges[i][0] <= ins.address < ranges[i][1] else "?"
                hits.setdefault(v if v in vals else o.imm, set()).add((fn, ins.mnemonic))
for v, s in hits.items():
    print(f"== {v:#x} ({v})")
    for fn, m in sorted(s):
        print(f"   {fn}")
