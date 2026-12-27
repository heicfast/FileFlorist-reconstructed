#!/usr/bin/env python3
"""Decode Swift small-string constants from fn_annotate.py disassembly output.
Handles mov/movk chains, negative movs (implicit high 1s), and ORR #0x8000...
discriminator marks. Usage: smallstr.py <disas-text-file>"""
import re, sys

def main():
    text = open(sys.argv[1]).read()
    regs = {}
    out = []
    for ln in text.splitlines():
        m = re.match(r'0x[0-9a-f]+\s+mov\s+x(\d+), (#?-?0x[0-9a-f]+)\s*$', ln)
        if m:
            v = int(m.group(2).replace('#',''), 16)
            if v >= 2**63: v -= 2**64
            regs[m.group(1)] = v
            continue
        m = re.match(r'0x[0-9a-f]+\s+movk\s+x(\d+), #0x([0-9a-f]+), lsl #(\d+)', ln)
        if m:
            r, v, sh = m.group(1), int(m.group(2), 16), int(m.group(3))
            regs[r] = (regs.get(r, 0) & ~(0xFFFF << sh) & 0xFFFFFFFFFFFFFFFF) | (v << sh)
            continue
        m = re.match(r'0x[0-9a-f]+\s+mov\s+w(\d+), #0x([0-9a-f]+)\s*$', ln)
        if m:
            regs[m.group(1)] = int(m.group(2), 16)  # note: wN aliases xN low half
            continue
        m = re.match(r'0x[0-9a-f]+\s+movk\s+w(\d+), #0x([0-9a-f]+), lsl #(\d+)', ln)
        if m:
            r, v, sh = m.group(1), int(m.group(2), 16), int(m.group(3))
            old = regs.get(r, 0)
            regs[r] = (old & ~(0xFFFF << sh) & 0xFFFFFFFFFFFFFFFF) | (v << sh)
            continue
        # pair store of a String literal (two 64-bit words)
        m = re.match(r'0x[0-9a-f]+\s+stp\s+x(\d+), x(\d+), \[', ln)
        if m:
            a, b = regs.get(m.group(1)), regs.get(m.group(2))
            if a is None or b is None:
                continue
            try:
                word1 = (a & 0xFFFFFFFFFFFFFFFF).to_bytes(8, 'little')
                word2 = (b & 0xFFFFFFFFFFFFFFFF).to_bytes(8, 'little')
            except OverflowError:
                continue
            cnt = word2[7]
            if 0xE1 <= cnt <= 0xEF:  # small-string discriminator E0|len, len 1..15
                n = cnt - 0xE0
                data = word1 + word2
                s = data[:n]
                try:
                    t = s.decode('utf-8')
                    if all(32 <= ord(c) < 0x10000 for c in t) and t.isprintable():
                        out.append((ln.split()[0], t))
                except UnicodeDecodeError:
                    pass
    seen = set()
    for addr, s in out:
        if s not in seen:
            seen.add(s)
            print(addr, repr(s))

if __name__ == "__main__":
    main()
