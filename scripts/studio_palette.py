#!/usr/bin/env python3
"""Decode every Tidy.Studio lazy colour static from the binary.

For each `one-time initialization function for <name>` (symbol _$s4Tidy6StudioO<name>_WZ):
  1. find the dynamicProvider closure pointer stored into the closure context,
  2. disassemble the closure and pull out:
       - the two hex constants (mov/movk pairs feeding the csel),
       - which branch (darkAqua-equal vs other) picks which,
       - the nil-appearance fallback.
Selection logic (verified on `shadow`): the array is [darkAqua, aqua]; the raw-guts
compare path stores 0-const when EQUAL; the string-compare path uses
`csel w19, C_eq, C_ne, ne` where `ne` == compare-result-true == equal.
So:  equal(darkAqua) -> DARK value, else -> LIGHT value, nil -> fallback.

Usage: studio_palette.py [--bin PATH]
"""
import sys, os, re, struct, json
import os
import capstone

REPO = os.environ.get("FF_REPO", os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
BIN = os.path.join(REPO, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist")
SYMS = os.path.join(REPO, "analysis/ffmain_symbols.txt")

d = open(BIN, "rb").read()
BASE = 0x100000000
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
md.detail = True

# symbol table
symtab = {}
ncmds = struct.unpack_from("<I", d, 16)[0]
off = 32
for _ in range(ncmds):
    cmd, cmdsize = struct.unpack_from("<II", d, off)
    if cmd == 0x2:
        symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", d, off + 8)
        strtab = d[stroff:stroff + strsize]
        for i in range(nsyms):
            n_strx, n_type, n_sect, n_desc, n_value = struct.unpack_from("<IBBHQ", d, symoff + i * 16)
            name = strtab[n_strx:strtab.index(b"\0", n_strx)].decode(errors="replace")
            if n_value:
                symtab.setdefault(n_value, []).append(name)
    off += cmdsize

once = {}
for a, ns in symtab.items():
  for n in ns:
    m = re.search(r"4Tidy6StudioO(\d+)([A-Za-z0-9_]+?)_WZ$", n)
    if m:
        nm = m.group(2)[: int(m.group(1))]
        once[nm] = a


def dis(addr, n=0x60):
    o = addr - BASE
    return list(md.disasm(d[o:o + n], addr))


def find_closure(once_addr):
    """Return the dynamicProvider closure address referenced by the once-fn."""
    ins = dis(once_addr, 0x80)
    adrp = {}
    for i in ins:
        if i.mnemonic == "adrp":
            adrp[i.operands[0].reg] = i.operands[1].imm
        elif i.mnemonic == "add" and len(i.operands) == 3 and i.operands[1].type == capstone.arm64.ARM64_OP_REG:
            r = i.operands[1].reg
            if r in adrp and i.operands[2].type == capstone.arm64.ARM64_OP_IMM:
                cand = adrp[r] + i.operands[2].imm
                # closure function pointers live in __TEXT and start with a prologue
                if 0x100000000 <= cand < 0x100700000 and cand not in symtab:
                    return cand
                if cand in symtab and any("cfU" in n for n in symtab[cand]):
                    return cand
    return None


def decode_closure(cl):
    ins = dis(cl, 0x260)
    consts = []      # (reg, value) from mov/movk pairs
    pending = {}
    for i in ins:
        if i.mnemonic == "mov" and len(i.operands) == 2 and i.operands[1].type == capstone.arm64.ARM64_OP_IMM:
            pending[i.operands[0].reg] = i.operands[1].imm
        elif i.mnemonic == "movk" and i.operands[1].type == capstone.arm64.ARM64_OP_IMM:
            r = i.operands[0].reg
            sh = i.operands[1].shift.value if i.operands[1].shift.type else 0
            pending[r] = pending.get(r, 0) | (i.operands[1].imm << sh)
        elif i.mnemonic == "mov" and i.operands[1].type == capstone.arm64.ARM64_OP_REG and i.operands[1].reg == capstone.arm64.ARM64_REG_WZR:
            pending[i.operands[0].reg] = 0
        elif i.mnemonic in ("csel",) :
            # csel w19, wzr, w8, ne  → eq: w8, ne: 0
            regs = [o.reg for o in i.operands[:3]]
            is_ne = i.cc == capstone.arm64.ARM64_CC_NE
            rn_v = 0 if md.reg_name(regs[1]) in ('wzr','xzr') else pending.get(regs[1])
            rm_v = 0 if md.reg_name(regs[2]) in ('wzr','xzr') else pending.get(regs[2])
            # cond true → rn. For `ne` after tst w24,#1: true means strings equal → dark
            dark = rn_v if is_ne else rm_v
            light = rm_v if is_ne else rn_v
            consts.append(("csel", dark, light, i.address))
        elif i.mnemonic == "cbz" and i.operands[1].type == capstone.arm64.ARM64_OP_IMM:
            # nil branch target: look ahead for the mov/movk pair that follows
            tgt = i.operands[1].imm
            j = ins.index(i)
            regs = {}
            for k in ins[j + 1:]:
                if k.address == tgt:
                    break
                if k.mnemonic == "mov" and k.operands[1].type == capstone.arm64.ARM64_OP_IMM:
                    regs[k.operands[0].reg] = k.operands[1].imm
                elif k.mnemonic == "movk" and k.operands[1].type == capstone.arm64.ARM64_OP_IMM:
                    r = k.operands[0].reg
                    sh = k.operands[1].shift.value if k.operands[1].shift.type else 0
                    regs[r] = regs.get(r, 0) | (k.operands[1].imm << sh)
            if regs:
                consts.append(("nil", list(regs.values())[0], i.address))
    return consts


out = {}
for nm, a in sorted(once.items()):
    cl = find_closure(a)
    if not cl:
        print(f"{nm:12s} once@{a:#x}: closure not found")
        continue
    c = decode_closure(cl)
    cs = [x for x in c if x[0] == "csel"]
    nil = [x for x in c if x[0] == "nil"]
    dark = cs[0][1] if cs else None
    light = cs[0][2] if cs else None
    nval = nil[0][1] if nil else None
    # the raw-guts fast path (b.eq) stores 0 or a const before the shared tail; report it
    out[nm] = dict(once=hex(a), closure=hex(cl), dark=dark, light=light, nil=nval)
    f = lambda v: "None" if v is None else f"{v:#08X}"
    print(f"{nm:12s} once@{a:#x} closure@{cl:#x}  dark={f(dark)} light={f(light)} nil={f(nval)}")
json.dump(out, open(os.environ.get("STUDIO_PALETTE", "/tmp/studio_palette.json"), "w"), indent=1)
