#!/usr/bin/env python3
"""List every call to Foundation's String.range(of:options:range:locale:) in the
binary with the tag test that follows it, so the rebuilt's `!= nil` conditions
can be audited against the branch direction (tag 1 = nil for this Optional).

Usage: python3 -I scripts/range_sites.py [--inverted]
Prints: address | function | the cmp/branch after the call | reading
"""
import bisect
import struct
import sys

import capstone

sys.path.insert(0, __file__.rsplit('/', 1)[0])
import ff_fn

RANGE_STUB = 0x1005f9ea8  # $sSy10FoundationE5range2of7optionsAB6localeSnySS5IndexVGSgqd__So22NSStringCompareOptionsVAiA6LocaleVSgtSyRd__lF


def main():
    show_inverted = '--inverted' in sys.argv
    b = ff_fn.Bin()
    b.cache = ff_fn.load_cache()
    syms = sorted(set((n[3], n[4]) for n in b.nlist if n[3] > 0x100000000 and n[4]))
    starts = [s[0] for s in syms]

    def owner(addr):
        i = bisect.bisect_right(starts, addr) - 1
        return syms[i][1] if i >= 0 else '?'

    # the code: from the first function to the last one in the symbol table
    lo = min(s[0] for s in syms)
    hi = max(s[0] for s in syms)
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_ARM)
    code = b.data[b.vm2off(lo):b.vm2off(hi)]
    insns = list(md.disasm(code, lo))
    index = {i.address: k for k, i in enumerate(insns)}
    rows = []
    for k, i in enumerate(insns):
        if i.mnemonic == 'bl' and i.op_str.startswith('#'):
            target = int(i.op_str[1:], 16)
            if target != RANGE_STUB:
                continue
            # the tag test follows within 12 instructions (after the Locale once-done call)
            cmp_insn = branch = None
            for j in insns[k + 1:k + 14]:
                if cmp_insn is None and j.mnemonic == 'cmp' and j.op_str.endswith('#1'):
                    cmp_insn = j
                elif cmp_insn is not None and j.mnemonic.startswith('b.'):
                    branch = j
                    break
            rows.append((i.address, owner(i.address), cmp_insn, branch))
    for addr, fn, cmp_insn, branch in rows:
        if cmp_insn is None:
            reading = 'no cmp #1 found'
        elif branch is None:
            reading = 'cmp without branch'
        else:
            taken_on_eq = branch.mnemonic in ('b.eq',)
            cond = 'equal' if taken_on_eq else 'not-equal'
            dest = branch.op_str
            reading = f'{branch.mnemonic:5} {dest} taken when tag {cond} (= {"nil" if taken_on_eq else "match"})'
        inverted = cmp_insn is not None and branch is not None and branch.mnemonic in ('b.eq',)
        if show_inverted and not inverted:
            continue
        print(f'0x{addr:x} | {fn[:70]} | {reading}')


if __name__ == '__main__':
    main()
