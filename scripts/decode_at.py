#!/usr/bin/env python3
"""decode_at.py — annotated disassembly at an address (api_decode's annotations).

Usage: FF_REPO=<repo> python3 -I scripts/decode_at.py <address> [size] [--grep REGEX]
"""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import api_decode  # noqa: E402  (imports parse the argv; we reset it first)

if __name__ == "__main__":
    addr = int(sys.argv[1], 0)
    size = int(sys.argv[2], 0) if len(sys.argv) > 2 and not sys.argv[2].startswith("--") else 200
    pat = re.compile(sys.argv[sys.argv.index("--grep") + 1]) if "--grep" in sys.argv else None
    import capstone
    b = api_decode.b
    off = b.vm2off(addr)
    pages = {}
    for ins in api_decode.md.disasm(b.data[off:off + size], addr):
        line = api_decode.annotate(ins, pages)
        if pat and not pat.search(line):
            continue
        print(line)
