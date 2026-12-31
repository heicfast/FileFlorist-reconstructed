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
prev = None
for ins in md.disasm(b.data[o:o + size], addr):
    note = ""
    ops = ins.op_str
    # adrp xN, page  followed by  add xM, xN, #imm  -> the cstring at page+imm
    if prev and prev[0] == "adrp" and ins.mnemonic == "add":
        r, imm = ops.split(", ")[1], ops.split("#")[1]
        if r == prev[1] and imm.startswith("0x"):
            try:
                cs = b.cstr(prev[2] + int(imm, 16))
            except Exception:
                cs = None
            if cs and 0 < len(cs) < 120 and all(32 <= ord(c) < 127 or c in "\n\t" for c in cs):
                note = '  ;; "' + cs + '"'
        prev = None
    else:
        prev = ("adrp", ops.split(", ")[0], int(ops.split("#")[1], 16)) if ins.mnemonic == "adrp" else None
    if ins.mnemonic in ("bl", "b") and ins.op_str.startswith("#0x"):
        t = int(ins.op_str[1:], 16)
        nm = names.get(t) or (b.sym(t) if hasattr(b, "sym") else None)
        if nm:
            note = "  -> " + str(nm)[:110]
    print(f"0x{ins.address:x}: {ins.mnemonic:<8} {ins.op_str}{note}")
