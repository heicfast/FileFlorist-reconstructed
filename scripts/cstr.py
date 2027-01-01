#!/usr/bin/env python3
"""Print the C string at a virtual address of the binary.

usage: python3 -I scripts/cstr.py 0xADDR [0xADDR ...]

Reads the raw bytes (not only the __cstring section, so a literal's bytes
can be checked wherever the compiler put them).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn  # noqa: E402

b = ff_fn.Bin()
for arg in sys.argv[1:]:
    a = int(arg, 16)
    o = b.vm2off(a)
    if o is None:
        print(hex(a), "<no bytes>")
        continue
    end = b.data.find(b"\0", o, o + 400)
    print(hex(a), repr(b.data[o:end].decode("utf-8", "replace")))
