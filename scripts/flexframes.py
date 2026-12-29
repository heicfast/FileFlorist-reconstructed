#!/usr/bin/env python3
"""Audit every SwiftUI._FlexFrameLayout.init call site: recover the six
Optional<CGFloat> arguments (value register x0/x2/x4/x6 + tag w1/w3/w5/w7) by
tracking mov/movk/fmov/ldr writes to x0..x7 in the basic block before the call.

Prints addr  min ideal max  minH idealH maxH  and the enclosing function.
"""
import struct, re, json, sys
import os
import capstone

REPO = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
D = open(REPO + '/analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist', 'rb').read()
BASE = 0x100000000
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN); md.detail = True
fx = json.load(open(REPO + '/analysis/FF_FIXUPS.json')); got = {int(k): v for k, v in fx['got'].items()}

# symbol table for function names
ncmds = struct.unpack_from('<I', D, 16)[0]; off = 32
for _ in range(ncmds):
    cmd, size = struct.unpack_from('<II', D, off)
    if cmd == 2: symoff, nsyms, stroff, strsize = struct.unpack_from('<IIII', D, off + 8); break
    off += size
funcs = []
for i in range(nsyms):
    strx, typ, sect, desc, val = struct.unpack_from('<IBBHQ', D, symoff + 16 * i)
    if typ & 0x0e == 0x0e and typ & 0x20:  # N_SECT | N_EXT
        end = D.index(b'\0', stroff + strx); funcs.append((val, D[stroff + strx:end].decode()))
funcs.sort()
import bisect
faddr = [f[0] for f in funcs]


def fname(a):
    i = bisect.bisect_right(faddr, a) - 1
    return funcs[i][1] if i >= 0 else '?'


# collect every bl site whose stub resolves to _FlexFrameLayout.init
def stub_sym(target):
    w = D[target - BASE: target - BASE + 12]
    w0, w1, w2 = struct.unpack('<III', w)
    if (w2 & 0xFFFFFC1F) != 0xD61F0000 or (w1 & 0xFFC00000) != 0xF9400000 or (w0 & 0x9F000000) != 0x90000000: return None
    imm = ((w0 >> 5) & 0x7FFFF) << 2 | ((w0 >> 29) & 3)
    if imm & (1 << 20): imm -= 1 << 21
    slot = (target & ~0xFFF) + (imm << 12) + (((w1 >> 10) & 0xFFF) << 3)
    return got.get(slot)

words = struct.unpack_from('<%dI' % ((0x1005f8000 - 0x100002868) // 4), D, 0x100002868 - BASE)
sites = []
cache = {}
for i, w in enumerate(words):
    if (w >> 26) == 0x25:
        imm = w & 0x3FFFFFF
        if imm >= 1 << 25: imm -= 1 << 26
        pc = 0x100002868 + 4 * i
        tgt = pc + 4 * imm
        if tgt not in cache: cache[tgt] = stub_sym(tgt)
        if cache[tgt] and 'FlexFrameLayout' in cache[tgt] and 'minWidth' in cache[tgt]:
            sites.append(pc)

def u2d(v):
    return struct.unpack('<d', struct.pack('<Q', v & (2**64 - 1)))[0]


rows = []
for a in sites:
    # disassemble backwards: decode 20 instructions before the call, keep those after the previous bl/ret
    start = a - 80
    ins = list(md.disasm(D[start - BASE:a - BASE], start))
    # cut at the last call/branch before the call
    cut = 0
    for k, i in enumerate(ins):
        if i.mnemonic in ('bl', 'blr', 'ret', 'b') or i.mnemonic.startswith('b.'):
            cut = k + 1
    ins = ins[cut:]
    regs = {}
    tags = {}
    for i in ins:
        m, o = i.mnemonic, i.operands
        if m in ('mov', 'movk', 'fmov') and o and o[0].type == capstone.arm64.ARM64_OP_REG:
            dn = md.reg_name(o[0].reg)
            if m == 'mov' and o[1].type == capstone.arm64.ARM64_OP_IMM:
                v = o[1].imm
                regs[dn] = v & (0xFFFFFFFF if dn.startswith('w') else 2**64 - 1)
            elif m == 'movk':
                sh = o[1].shift.value if o[1].shift.type else 0
                regs[dn] = (regs.get(dn, 0) & ~(0xFFFF << sh) | (o[1].imm << sh)) & (2**64 - 1)
            elif m == 'fmov' and o[1].type in (capstone.arm64.ARM64_OP_IMM, capstone.arm64.ARM64_OP_FP):
                regs[dn] = o[1].fp
            elif m == 'mov' and o[1].type == capstone.arm64.ARM64_OP_REG:
                src = md.reg_name(o[1].reg)
                if src in regs: regs[dn] = regs[src]
                elif src.startswith('xzr') or src == 'wzr': regs[dn] = 0
                else: regs.pop(dn, None)
            elif m == 'fmov' and o[1].type == capstone.arm64.ARM64_OP_REG:
                src = md.reg_name(o[1].reg)
                if src in regs: regs[dn] = u2d(regs[src]) if isinstance(regs[src], int) else regs[src]
                else: regs.pop(dn, None)
            else:
                regs.pop(dn, None)
    def val(r):
        v = regs.get(r)
        return None if v is None else (u2d(v) if isinstance(v, int) else float(v))
    def tag(r):
        return regs.get(r, '?')
    rows.append((a, val('x0'), tag('w1'), val('x2'), tag('w3'), val('x4'), tag('w5'), val('x6'), tag('w7'), val('x1') ))

print(len(sites), 'call sites')
def fmt(v, t):
    if v is None: return '?'
    return 'nil' if t == 1 else (('inf' if v == float('inf') else ('%g' % v)) + ('' if t == 0 else '?%s' % t))
seen = {}
for r in rows:
    key = (fmt(r[1], r[2]), fmt(r[3], r[4]), fmt(r[5], r[6]), fmt(r[7], r[8]))
    seen.setdefault(key, []).append(r[0])
for k, v in sorted(seen.items(), key=lambda kv: -len(kv[1])):
    print(f"min={k[0]:8s} ideal={k[1]:8s} max={k[2]:8s} minH={k[3]:8s}  x{len(v):3d}  e.g. {', '.join(hex(a) for a in v[:4])}  [{fname(v[0])[:70]}]")
