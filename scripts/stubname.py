#!/usr/bin/env python3
"""Resolve stub addresses to imported symbol names.

usage: python3 -I scripts/stubname.py 0xADDR [0xADDR ...]

Each __stubs slot is resolved through the chained-fixup bind table
(api_decode.name_at), so `bl #0x1005f…` targets in a listing can be read
without guessing from the neighbourings.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import api_decode  # noqa: E402

for arg in sys.argv[1:]:
    print(arg, api_decode.name_at(int(arg, 16)))
