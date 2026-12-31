#!/usr/bin/env python3
"""addr_xref.py — every debug-map function whose code forms a given address with
adrp+add (data, strings, statics), with the function's unit and size.
Usage: FF_REPO=<repo> python3 -I scripts/addr_xref.py 0xADDR [0xADDR ...]
"""
import os, sys, collections
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402
import capstone  # noqa: E402

ROOT = os.environ["FF_REPO"]
targets = set(int(a, 0) for a in sys.argv[1:])
b = ff_fn.Bin(os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"))
b.cache = ff_fn.load_cache()
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
md.detail = True
A = capstone.arm64
groups = ff_fn.debug_map(b)
hits = collections.defaultdict(list)
for (mod, base), fns in groups.items():
    if mod is None:
        continue
    for fn in fns:
        addr, size = fn["addr"], fn["size"]
        if not addr or not size or size > 200000:
            continue
        o = b.vm2off(addr)
        if o is None:
            continue
        pages = {}
        found = set()
        for ins in md.disasm(b.data[o:o + size], addr):
            ops = ins.operands
            if ins.mnemonic == "adrp" and len(ops) == 2:
                pages[ops[0].reg] = ops[1].imm
            elif ins.mnemonic == "add" and len(ops) == 3 and ops[1].type == A.ARM64_OP_REG and ops[2].type == A.ARM64_OP_IMM and ops[1].reg in pages:
                t = pages[ops[1].reg] + ops[2].imm
                if t in targets:
                    found.add(t)
            elif ins.mnemonic == "ldr" and len(ops) == 2 and ops[1].type == A.ARM64_OP_MEM and ops[1].mem.base in pages and ops[1].mem.index == 0:
                t = pages[ops[1].mem.base] + ops[1].mem.disp
                if t in targets:
                    found.add(t)
        for t in found:
            hits[t].append((f"{mod}/{base}", addr, size, fn["name"]))
for t in sorted(targets):
    print(f"== 0x{t:x}: {len(hits[t])} function(s)")
    for unit, a, s, n in sorted(hits[t], key=lambda r: -r[2]):
        print(f"   0x{a:x} {s:6d} {unit:24s} {n[:150]}")
