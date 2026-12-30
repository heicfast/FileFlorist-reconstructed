#!/usr/bin/env python3
"""xrefs_to.py — every function whose code references an address (adrp+add, adrp+ldr, or a bl/b/adr target).

Usage: FF_REPO=<repo> python3 -I scripts/xrefs_to.py <address> [more addresses...]
Prints the enclosing function (from the debug map) and the referencing instruction.
"""
import os, sys, struct, capstone
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402

b = ff_fn.Bin()
b.cache = ff_fn.load_cache()
targets = {int(a, 0) for a in sys.argv[1:]}
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
md.detail = True
A = capstone.arm64
# function ranges from the debug map
ranges = []
g = ff_fn.debug_map(b)
for (mod, f), fns in g.items():
    for x in fns:
        if x.get("stab") == "FUN" and x["size"]:
            ranges.append((x["addr"], x["addr"] + x["size"], f"{x['name'][:110]} [{mod}/{f}]"))
ranges.sort()
import bisect
starts = [r[0] for r in ranges]


def enclosing(addr):
    i = bisect.bisect_right(starts, addr) - 1
    if 0 <= i < len(ranges) and ranges[i][0] <= addr < ranges[i][1]:
        return ranges[i][2]
    return "?"


# text section: find via section table
import subprocess
seg = b.section_of(0x100003000) if hasattr(b, "section_of") else None
d = b.data
# decode the whole __TEXT __text linearly is too heavy; instead scan for adrp page matches:
# the target page = addr & ~0xfff, the low 12 bits = offset
pages = {t & ~0xFFF for t in targets}
low = {t: t & 0xFFF for t in targets}
# find __text range from Mach-O section headers
off = 32
nt = struct.unpack_from("<I", d, 16)[0]
text = None
for _ in range(nt):
    cmd, cmdsize = struct.unpack_from("<II", d, off)
    if cmd == 0x19:  # LC_SEGMENT_64
        nsects = struct.unpack_from("<I", d, off + 64)[0]
        for s in range(nsects):
            so = off + 72 + 80 * s
            name = d[so:so + 16].split(b"\0")[0]
            segname = d[so + 16:so + 32].split(b"\0")[0]
            addr, size, fileoff = struct.unpack_from("<QQI", d, so + 32)
            if segname == b"__TEXT" and name == b"__text":
                text = (addr, size, fileoff)
    off += cmdsize
if not text:
    sys.exit("no __text")
addr0, size, fileoff = text
code = d[fileoff:fileoff + size]
# brute force: look for adrp instructions with the target page
# adrp encoding: op=1, immlo bits 29-30, immhi bits 5-23, rd bits 0-4
hits = {}
for i in range(0, len(code) - 4, 4):
    w = struct.unpack_from("<I", code, i)[0]
    if w & 0x9F000000 != 0x90000000:
        continue
    pc = addr0 + i
    immlo = (w >> 29) & 3
    immhi = (w >> 5) & 0x7FFFF
    imm = (immhi << 2) | immlo
    if imm & (1 << 20):
        imm -= (1 << 21)
    page = ((pc >> 12) + imm) << 12
    if page in pages:
        rd = w & 0x1F
        # look at the next 12 instructions for add x, rd, #imm / ldr x, [rd, #imm]
        regs = {rd}
        for j in range(1, 12):
            w2 = struct.unpack_from("<I", code, i + 4 * j)[0]
            # add (immediate) 64-bit: sf=1 op=0 S=0 100010 sh imm12 Rn Rd
            if w2 & 0xFF800000 == 0x91000000:
                rn = (w2 >> 5) & 0x1F
                if rn in regs:
                    imm12 = (w2 >> 10) & 0xFFF
                    t = page + imm12
                    if t in targets:
                        hits.setdefault(t, []).append((pc, "adrp+add", enclosing(pc + 4 * j)))
            # ldr (unsigned offset) 64-bit: 1111100101 imm12 Rn Rt
            if w2 & 0xFFC00000 == 0xF9400000:
                rn = (w2 >> 5) & 0x1F
                if rn in regs:
                    imm12 = ((w2 >> 10) & 0xFFF) * 8
                    t = page + imm12
                    if t in targets:
                        hits.setdefault(t, []).append((pc, "adrp+ldr", enclosing(pc + 4 * j)))
            # ldr 32-bit
            if w2 & 0xFFC00000 == 0xB9400000:
                rn = (w2 >> 5) & 0x1F
                if rn in regs:
                    imm12 = ((w2 >> 10) & 0xFFF) * 4
                    t = page + imm12
                    if t in targets:
                        hits.setdefault(t, []).append((pc, "adrp+ldr32", enclosing(pc + 4 * j)))
# bl / b targets
for i in range(0, len(code) - 4, 4):
    w = struct.unpack_from("<I", code, i)[0]
    if w & 0x7C000000 == 0x14000000:  # b / bl
        imm26 = w & 0x3FFFFFF
        if imm26 & (1 << 25):
            imm26 -= (1 << 26)
        t = addr0 + i + imm26 * 4
        if t in targets:
            hits.setdefault(t, []).append((addr0 + i, "b/bl", enclosing(addr0 + i)))
for t in sorted(targets):
    print(f"== {t:#x}")
    seen = set()
    for pc, kind, fn in sorted(hits.get(t, [])):
        key = (fn, kind)
        if key in seen:
            continue
        seen.add(key)
        print(f"   {pc:#x} {kind:9s} in {fn}")
