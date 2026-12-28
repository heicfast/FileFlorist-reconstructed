#!/usr/bin/env python3
"""Decode Swift small-string constants from arm64 disassembly (mov/movk + stp pairs)."""
import re
import sys

def decode(dis_text):
    regs = {}
    strings = []
    lines = dis_text.splitlines()
    for ln in lines:
        m = re.match(r'0x[0-9a-f]+\s+mov\s+x(\d+), #0x([0-9a-f]+)\s*$', ln)
        if m:
            regs[m.group(1)] = int(m.group(2), 16)
            continue
        m = re.match(r'0x[0-9a-f]+\s+movk\s+x(\d+), #0x([0-9a-f]+), lsl #(\d+)', ln)
        if m:
            r = m.group(1)
            v = int(m.group(2), 16)
            sh = int(m.group(3))
            regs[r] = regs.get(r, 0) | (v << sh)
            continue
        m = re.match(r'0x[0-9a-f]+\s+stp\s+x(\d+), x(\d+), \[', ln)
        if m:
            a, b = m.group(1), m.group(2)
            va, vb = regs.get(a), regs.get(b)
            if va is not None and vb is not None:
                data = va.to_bytes(8, 'little')
                cnt = vb >> 56
                if 0 <= cnt <= 8:
                    txt = ''.join(chr(c) if 32 <= c < 127 else '.' for c in data[:cnt])
                    strings.append((ln.split()[0], txt))
                elif vb & 0xFFFFFFFF00000000 == 0 and 0 < (vb & 0xFFFF) < 9:
                    # count stored low? unlikely; skip
                    pass
            regs.pop(a, None)
            regs.pop(b, None)
            continue
        m = re.match(r'0x[0-9a-f]+\s+str\s+x(\d+), \[', ln)
        if m:
            regs.pop(m.group(1), None)
    return strings

if __name__ == '__main__':
    text = open(sys.argv[1]).read()
    for addr, s in decode(text):
        if s.strip('.'):
            print(addr, repr(s))
