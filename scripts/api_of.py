#!/usr/bin/env python3
"""Extract the app's API surface for given type names from the demangled symbols.
Usage: python3 api_of.py TypeName [TypeName...]
"""
import sys, re

DEM = "/home/z/my-project/analysis/ffmain_demangled.txt"


def main():
    types = sys.argv[1:]
    lines = []
    seen = set()
    with open(DEM) as f:
        for line in f:
            line = line.rstrip("\n")
            for t in types:
                # match "TidyCore.TYPE." or "Tidy.TYPE." at a word boundary
                if re.search(rf"(?:^| )(?:static )?(?:async )?T(?:idy|idyCore)\.{t}\.", line) or \
                   re.search(rf"(?:^| )(?:static )?(?:async )?T(?:idy|idyCore)\.{t}\(", line):
                    if "resume partial" in line or "partial apply" in line or "outlined" in line:
                        continue
                    key = line
                    if key not in seen:
                        seen.add(key)
                        lines.append(line)
    # dedupe "async function pointer to X" vs "X" pairs
    final = []
    asfp = set()
    for l in lines:
        if l.startswith("async function pointer to "):
            asfp.add(l[len("async function pointer to "):])
    for l in lines:
        if l.startswith("async function pointer to ") and l[len("async function pointer to "):] in asfp:
            # keep the pointer form only if the plain form is absent
            plain = l[len("async function pointer to "):]
            if any(x == plain for x in lines):
                continue
        final.append(l)
    for l in final:
        print(l)


if __name__ == "__main__":
    main()
