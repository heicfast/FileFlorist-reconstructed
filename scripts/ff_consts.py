#!/usr/bin/env python3
"""ff_consts.py — list the double constants materialised in an ff_fn.py dump
(mov/movk x8 + fmov dN, x8; fmov dN, #imm; ldr qN/dN literals), with their
addresses, so every literal in a drawing routine can be tied to its call site.

Usage: python3 -I ff_consts.py /tmp/ps/draw.txt
"""
import re, struct, sys

pat = re.compile(r'0x([0-9a-f]+): (movk?|fmov|ldr)\s+(.*)$')


def main():
    path = sys.argv[1]
    regx8 = 0
    rows = []
    for line in open(path, encoding="utf-8", errors="replace"):
        m = pat.match(line.rstrip("\n"))
        if not m:
            continue
        addr, op, ops = int(m.group(1), 16), m.group(2), m.group(3)
        mm = re.match(r'x8, #(-?0x[0-9a-f]+)(?:, lsl #(\d+))?$', ops)
        if op == "mov" and mm:
            v = int(mm.group(1), 16)
            if v < 0:
                v &= (1 << 64) - 1  # `mov` of a negative literal: the 16-bit field sign-extended to 64 bits
            sh = int(mm.group(2)) if mm.group(2) else 0
            regx8 = v << sh
        elif op == "movk" and mm:
            sh = int(mm.group(2)) if mm.group(2) else 0
            v = int(mm.group(1), 16)
            regx8 = (regx8 & ~(0xFFFF << sh)) | (v << sh)
        elif op == "fmov":
            if re.match(r'd\d+, x8$', ops):
                val = struct.unpack('<d', struct.pack('<Q', regx8 & ((1 << 64) - 1)))[0]
                rows.append((addr, ops, val, regx8 & ((1 << 64) - 1)))
            elif re.search(r'd\d+, #', ops):
                val = float(ops.split('#')[1])
                rows.append((addr, ops, val, None))
        elif op == "ldr" and re.match(r'[qd]\d+, \[x8, #0x[0-9a-f]+\]', ops):
            # raw comment carries the bytes: "raw 0x4014… dbl=5.0"
            mm2 = re.search(r'raw (0x[0-9a-f]+) dbl=([-0-9.e+]+)', ops)
            if mm2:
                val = struct.unpack('<d', struct.pack('<Q', int(mm2.group(1), 16)))[0]
                rows.append((addr, ops.split(' ;;')[0], val, int(mm2.group(1), 16)))
    for a, o, v, h in rows:
        hs = f" (0x{h:016x})" if h is not None else ""
        print(f"0x{a:x}: {o:40s} = {v!r}{hs}")


if __name__ == "__main__":
    main()
