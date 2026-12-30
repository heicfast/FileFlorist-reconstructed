#!/usr/bin/env python3
"""Decode a Swift static-literal initializer (dictionary / array of small strings)
by simulating its register + stack stores.  Prints every `strb` key tag and every
`stp`-stored String (two words: first 8 bytes, then tail + 0xEn/0xAn discriminator)
in store order, so a `[Kind: (String, String)]` table reads off directly.

Usage: FF_REPO=<repo> python3 -I scripts/ffstatic.py 0xADDR [size]
"""
import sys, os, re, struct, bisect
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fffn


def main():
    q = sys.argv[1]
    va = int(q.split(":")[0], 16)
    data, segs, sects, syms, dem, binds, stubmap, objcstub, md = fffn.load()
    if ":" in q:
        size = int(q.split(":")[1], 0)
    else:
        sv = sorted(syms); i = bisect.bisect_right(sv, va)
        size = (sv[i] if i < len(sv) else va + 8000) - va
    strs, calls, dis, types, fps = fffn.inventory(va, None, size, {})
    regs = {}
    stack = {}   # sp offset -> 8-byte word value
    out = []     # (addr, kind, text)
    for line in dis:
        m = re.match(r"0x([0-9a-f]+)\s+(mov|movk)\s+([xw])(\d+), (#-?0x[0-9a-f]+|#-?[0-9]+)(?:, lsl #(\d+))?", line)
        if m:
            a, mn, w, r, v, sh = m.groups()
            v = v.replace("#", ""); v = int(v, 16) if "0x" in v else int(v, 10); sh = int(sh or 0)
            key = "x" + r
            if mn == "mov":
                regs[key] = (v << sh) & ((1 << 64) - 1)
            else:
                regs[key] = (regs.get(key, 0) & ~(0xFFFF << sh)) | (v << sh)
            continue
        m = re.match(r"0x([0-9a-f]+)\s+strb\s+w(\d+), \[sp, #(0x[0-9a-f]+|[0-9]+)\]", line)
        if m:
            a, r, off = m.groups()
            oo = off.replace("#", ""); stack[int(oo, 16) if "0x" in oo else int(oo, 10)] = ("byte", regs.get("x" + r, 0) & 0xFF)
            out.append((a, "KEY", regs.get("x" + r, 0) & 0xFF))
            continue
        m = re.match(r"0x([0-9a-f]+)\s+stp\s+x(\d+), x(\d+), \[sp, #(0x[0-9a-f]+|[0-9]+)\]", line)
        if m:
            a, r0, r1, off = m.groups()
            o = int(off.replace("#", ""), 16) if "0x" in off else int(off)
            stack[o] = ("word", regs.get("x" + r0, 0)); stack[o + 8] = ("word", regs.get("x" + r1, 0))
            continue
        m = re.match(r"0x([0-9a-f]+)\s+stur?\s+x(\d+), \[sp, #(0x[0-9a-f]+|[0-9]+)\]", line)
        if m:
            a, r0, off = m.groups()
            stack[int(off.replace("#", ""), 16) if "0x" in off else int(off)] = ("word", regs.get("x" + r0, 0))
            continue
        m = re.match(r"0x([0-9a-f]+)\s+stp\s+x(\d+), x(\d+), \[sp\]", line)
        if m:
            a, r0, r1 = m.groups()
            stack[0] = ("word", regs.get("x" + r0, 0)); stack[8] = ("word", regs.get("x" + r1, 0))
            continue
        m = re.match(r"0x([0-9a-f]+)\s+bl\s", line)
        if m:   # calls clobber x0-x18
            for i in range(0, 18):
                regs.pop("x%d" % i, None)
    # walk the stack: a String is (word0, word1) where word1's top nibble is A-F
    offs = sorted(stack)
    i = 0
    print(f"== stack dump of {va:#x} ({len(offs)} slots)")
    while i < len(offs):
        o = offs[i]; kind, v = stack[o]
        if kind == "byte":
            print(f"  sp+{o:#05x}  KEY tag = {v}")
            i += 1; continue
        # try a String at (o, o+8)
        if i + 1 < len(offs) and offs[i + 1] == o + 8 and stack[o + 8][0] == "word":
            w1 = stack[o + 8][1]
            if (w1 >> 56) >= 0xA0 and (w1 >> 56) < 0xE0 or (w1 >> 56) >= 0xE0:
                ln = (w1 >> 56) & 0x0F
                b = (v.to_bytes(8, "little") + (w1 & 0x00FFFFFFFFFFFFFF).to_bytes(8, "little"))[:ln]
                try:
                    t = b.decode("utf-8")
                    if all(c.isprintable() for c in t):
                        print(f"  sp+{o:#05x}  STRING {t!r}")
                        i += 2; continue
                except UnicodeDecodeError:
                    pass
            if w1 == 0 or w1 < 0x100000000:
                print(f"  sp+{o:#05x}  words {v:#x} {w1:#x}")
                i += 2; continue
            # large string literal: (count|flags, pointer)
            cnt = v & 0x0FFFFFFFFFFFFFFF
            p = (w1 & ((1 << 36) - 1)) + 0x100000000 if (w1 & ((1 << 36) - 1)) else 0
            s = fffn.cstr_at(data, segs, p) if p else None
            if s is not None and cnt < 500:
                print(f"  sp+{o:#05x}  LARGE STRING {s[:cnt]!r}")
            else:
                print(f"  sp+{o:#05x}  ptr {v:#x} {w1:#x}")
            i += 2; continue
        print(f"  sp+{o:#05x}  word {v:#x}")
        i += 1


if __name__ == "__main__":
    main()
