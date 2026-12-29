#!/usr/bin/env python3
"""Scan __text (raw word scan, no disassembly) for double constants materialised
as movz/movk chains or the single `mov xN, #imm` FP-pattern form, and report the
sites for the requested values.  Usage: doubleconsts.py 620 416 480 ... | --all
"""
import struct, sys
import os
import numpy as np

REPO = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
D = open(REPO + '/analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist', 'rb').read()
BASE = 0x100000000
TA, TS = 0x100002868, 6238804
w = np.frombuffer(D, dtype='<u4', count=TS // 4, offset=TA - BASE).astype(np.int64)
vals = {}


def add(v, pc):
    vals.setdefault(v, []).append(pc)


for k in range(len(w)):
    x = int(w[k])
    if (x & 0xFF800000) == 0xF2800000 and ((x >> 21) & 3) == 3:   # movk xN, #imm, lsl #48
        rd = x & 31
        acc = ((x >> 5) & 0xFFFF) << 48
        j = k - 1
        ok = False
        while j >= 0 and k - j <= 4:
            p = int(w[j])
            if (p & 31) != rd:
                break
            if (p & 0xFF800000) == 0xD2800000:     # movz xN, #imm, lsl hw — the chain start
                hw = (p >> 21) & 3
                acc |= ((p >> 5) & 0xFFFF) << (16 * hw)
                ok = True
                break
            if (p & 0xFF800000) == 0xF2800000:     # movk xN, #imm, lsl hw
                hw = (p >> 21) & 3
                acc |= ((p >> 5) & 0xFFFF) << (16 * hw)
            else:
                break
            j -= 1
        if ok:
            add(struct.unpack('<d', struct.pack('<Q', acc & (2**64 - 1)))[0], TA + 4 * k)
# single-instruction patterns: movz xN, #imm16, lsl #48 (e.g. 48.0 = 0x4048000000000000)
for k in range(len(w)):
    x = int(w[k])
    if (x & 0xFF800000) == 0xD2800000 and ((x >> 21) & 3) == 3:
        acc = ((x >> 5) & 0xFFFF) << 48
        add(struct.unpack('<d', struct.pack('<Q', acc))[0], TA + 4 * k)

if '--all' in sys.argv:
    for v in sorted(vals):
        print(f"{v!r:>24} x{len(vals[v]):3d}  {', '.join(hex(a) for a in vals[v][:3])}")
else:
    for a in sys.argv[1:]:
        try:
            want = float(a)
        except ValueError:
            continue
        sites = vals.get(want, [])
        print(f"{want!r:>24}: {len(sites)} site(s)  {', '.join(hex(s) for s in sites[:10])}")
