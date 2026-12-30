#!/usr/bin/env python3
"""symfile.py — which object file (source) each matching symbol was compiled into."""
import sys, os, re, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn

def main():
    pats = sys.argv[1:]
    b = ff_fn.Bin(); b.cache = ff_fn.load_cache()
    g = ff_fn.debug_map(b)
    byfile = collections.OrderedDict()
    for (mod, f), lst in g.items():
        for x in lst:
            if x["stab"] != "FUN":
                continue
            for p in pats:
                if re.search(p, x["name"]) and "specializ" not in x["name"] and "resume" not in x["name"] and "partial apply" not in x["name"] and "pointer" not in x["name"]:
                    byfile.setdefault(f or "?", []).append((x["addr"], x["size"], x["name"]))
                    break
    for f, lst in byfile.items():
        print(f"== {f}")
        for a, s, n in sorted(lst):
            print(f"   {a:#x} {s:6d} {n[:150]}")

if __name__ == "__main__":
    main()
