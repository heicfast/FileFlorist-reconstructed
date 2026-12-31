#!/usr/bin/env python3
"""ff_full.py — every instruction of an address range (the default ff_fn listing
drops the "uninteresting" mov/ldp/add lines, which hides operand order around
string appends).  Branch targets are annotated with the debug-map symbol, stubs
with the imported name.

Usage: FF_REPO=<repo> python3 -I scripts/ff_full.py @0xADDR SIZE [--no-filter]
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402
import capstone  # noqa: E402

ROOT = os.environ["FF_REPO"]
argv = [a for a in sys.argv[1:] if not a.startswith("--no")]
addr = int(argv[0][1:], 16)
size = int(argv[1], 0)
b = ff_fn.Bin(os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"))
b.cache = ff_fn.load_cache()
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
o = b.vm2off(addr)
names = {}
sn = b.stub_names
if callable(sn):
    sn = sn()
for a, n in sn.items():
    names[a] = n
for ins in md.disasm(b.data[o:o + size], addr):
    note = ""
    if ins.mnemonic in ("bl", "b") and ins.op_str.startswith("#0x"):
        t = int(ins.op_str[1:], 16)
        nm = names.get(t) or (b.sym(t) if hasattr(b, "sym") else None)
        if nm:
            note = "  -> " + str(nm)
    print(f"0x{ins.address:x}: {ins.mnemonic:<8} {ins.op_str}{note}")
