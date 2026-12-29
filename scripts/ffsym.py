#!/usr/bin/env python3
"""Look up symbols in the original binary by regex over the DEMANGLED name.

Usage: python3 -I ffsym.py REGEX [--bin PATH] [--max N]
   Prints: address  size-hint  demangled name (truncated to 200 chars).
"""
import sys, os, re, struct, bisect

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import ffdis2  # noqa: E402

def main():
    pat = re.compile(sys.argv[1])
    binpath = ffdis2.BIN_DEFAULT
    if "--bin" in sys.argv:
        binpath = sys.argv[sys.argv.index("--bin") + 1]
    mx = 40
    if "--max" in sys.argv:
        mx = int(sys.argv[sys.argv.index("--max") + 1])
    data, segs, sects, syms = ffdis2.load(binpath)
    addrs = [s[0] for s in syms]
    n = 0
    for i, (a, name) in enumerate(syms):
        d = ffdis2.demangled(name)
        if pat.search(d):
            nxt = syms[i + 1][0] if i + 1 < len(syms) else a
            print(f"0x{a:x}  +{min(nxt - a, 0x10000):5d}  {d[:200]}")
            n += 1
            if n >= mx:
                print("... (more)")
                break
    print(f"[{n} shown]")

if __name__ == "__main__":
    main()
