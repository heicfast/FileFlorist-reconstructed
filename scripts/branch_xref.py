#!/usr/bin/env python3
"""branch_xref.py — find every reference to an address across __text.

Usage: FF_REPO=<repo> python3 -I branch_xref.py [--bl] [--adrp] ADDR [ADDR ...]
  --bl    (default when neither flag is given) direct `bl` / `b` instructions to ADDR —
          tail calls and awaited calls into the same function are `b`, which callers.py
          (bl only) never lists.
  --adrp  `adrp X, page` + `add X, X, off` pairs that materialise ADDR (a resume-function
          address stored into a task_alloc'd context, or a __const slot).
Prints `site  kind  -> target  in <function>`.

Awaited async calls go through a relative function-pointer slot, not either of these:
see relptrs.py for those.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn  # noqa: E402
import capstone  # noqa: E402


def main():
    argv = sys.argv[1:]
    do_bl = "--bl" in argv or "--adrp" not in argv
    do_adrp = "--adrp" in argv
    targets = {int(a, 16) for a in argv if not a.startswith("--")}
    if not targets:
        print(__doc__)
        return 2
    b = ff_fn.Bin()
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    for seg, sect, addr, size, o, flags, r1, r2 in b.sects:
        if sect != "__text":
            continue
        code = b.data[o:o + size]
        adrp = {}
        for ins in md.disasm(code, addr):
            hit = None
            if do_bl and ins.mnemonic in ("bl", "b") and ins.op_str.startswith("#0x"):
                t = int(ins.op_str[1:], 16)
                if t in targets:
                    hit = (ins.mnemonic, t)
            elif do_adrp and ins.mnemonic == "adrp":
                r = ins.reg_name(ins.operands[0].reg)
                adrp[r] = (ins.operands[1].imm, ins.address)
            elif do_adrp and ins.mnemonic == "add" and len(ins.operands) == 3 \
                    and ins.operands[2].type == capstone.arm64.ARM64_OP_IMM:
                src = ins.reg_name(ins.operands[1].reg)
                if src in adrp and ins.address - adrp[src][1] < 0x100:
                    t = adrp[src][0] + ins.operands[2].imm
                    if t in targets:
                        hit = ("adrp+add", t)
            if hit:
                s = b.sym(ins.address)
                name = ff_fn.swift_demangle(s[1]) if s else "?"
                print(f"0x{ins.address:x} {hit[0]:8s} -> 0x{hit[1]:x}  in {name}"[:220])
    print("done")
    return 0


if __name__ == "__main__":
    sys.exit(main())
