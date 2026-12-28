#!/usr/bin/env python3
"""Build a mangled->demangled map from analysis/ffmain_demangled.txt.
The demangled dump is ordered identically to the raw symbol names, so pair
lines positionally with the binary's symbol table (both nm-style listings)."""
import lief, json

BIN = "/home/z/my-project/analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"
b = lief.MachO.parse(BIN).at(0)
raw = [s.name for s in b.symbols if s.value]
dem = [line.rstrip("\n") for line in open("/home/z/my-project/analysis/ffmain_demangled.txt", encoding="utf-8", errors="replace")]

# The demangled dump may include headers/wrappers; align by matching count.
table = {}
di = 0
for name in raw:
    # advance the demangled pointer until its line references this symbol's
    # tail (the demangler rewrites the mangled name in place)
    tail = name[:40]
    while di < len(dem):
        line = dem[di]
        di += 1
        if line.startswith(name) or (tail and tail in line):
            table[name] = line
            break
        # some lines are continuation/extra - keep scanning
print(f"raw symbols: {len(raw)}, matched: {len(table)}")
json.dump(table, open("/home/z/my-project/analysis/mangled2demangled.json", "w"))
