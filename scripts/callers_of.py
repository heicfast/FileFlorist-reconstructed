#!/usr/bin/env python3
"""callers_of.py — every function in the debug map that calls/jumps to the given addresses.
Usage: FF_REPO=<repo> python3 -I scripts/callers_of.py 0xADDR [0xADDR ...]"""
import os, sys
sys.path.insert(0, "scripts")
import ff_fn, capstone
b = ff_fn.Bin(os.path.join(os.environ["FF_REPO"], "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"))
b.cache = ff_fn.load_cache()
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN); md.detail = True
targets = [int(a, 0) for a in sys.argv[1:]]
groups = ff_fn.debug_map(b)
seen = set()
for (mod, base), fns in groups.items():
    for f in fns:
        if not f["size"] or f["addr"] in seen: continue
        seen.add(f["addr"])
        o = b.vm2off(f["addr"])
        if o is None: continue
        for ins in md.disasm(b.data[o:o + f["size"]], f["addr"]):
            if ins.mnemonic in ("bl", "b") and ins.operands and ins.operands[0].type == capstone.arm64.ARM64_OP_IMM and ins.operands[0].imm in targets:
                print(f'{mod}/{base} 0x{f["addr"]:x} {f["size"]} {f["name"][:120]}  @0x{ins.address:x} {ins.mnemonic} -> 0x{ins.operands[0].imm:x}')
