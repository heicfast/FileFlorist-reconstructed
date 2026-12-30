#!/usr/bin/env python3
"""symaddr.py — address/size of functions (or other symbols) whose demangled name matches a regex."""
import sys, os, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn

def main():
    pats = sys.argv[1:]
    b = ff_fn.Bin(); b.cache = ff_fn.load_cache()
    g = ff_fn.debug_map(b)
    seen = set()
    for (mod, f), lst in g.items():
        for x in lst:
            n = x["name"]
            for p in pats:
                if re.search(p, n) and (x["addr"], n) not in seen:
                    seen.add((x["addr"], n))
                    print(f"{x['addr']:#x} {x['size']:6d} {x['stab']:5s} {mod or '-':10s} {n[:200]}")

if __name__ == "__main__":
    main()
