#!/usr/bin/env python3
"""Deep-dive evidence extractor: demangle every symbol matching a regex.
Usage: python3 scripts/file_evidence.py <regex> [more regexes...]
"""
import sys, re, subprocess

SYM = "analysis/ffmain_symbols.txt"
DEMANGLE = "/tmp/tcdl/toolchain-pkg/usr/bin/swift-demangle"


def main():
    pats = [re.compile(p) for p in sys.argv[1:]]
    rows = []
    with open(SYM) as f:
        for line in f:
            line = line.rstrip("\n")
            if not line.startswith("_$"):
                continue
            if any(p.search(line) for p in pats):
                rows.append(line)
    print(f"{len(rows)} symbols matched", file=sys.stderr)
    p = subprocess.run([DEMANGLE], input="\n".join(rows),
                       capture_output=True, text=True)
    dem = p.stdout.rstrip("\n").split("\n")
    for mangled, d in zip(rows, dem):
        print(d)


if __name__ == "__main__":
    main()
