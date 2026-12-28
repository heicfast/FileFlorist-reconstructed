#!/usr/bin/env python3
"""Decode a Swift enum string-getter switch: for each case block, resolve the
returned String literal (data pointer + count) following the mov/movk/add
count-computation idioms.
Usage: python3 scripts/decode_strgetter.py <macho> <start-hex> <end-hex>
"""
import sys, struct
import capstone

sys.path.insert(0, 'scripts')
from deep_disas import load


def vm2off(segs, vm):
    for (nm, va, vsz, fo, fsz) in segs:
        if va <= vm < va + vsz:
            return fo + (vm - va)
    return None


def read_at(data, segs, addr, count):
    for (nm, va, vsz, fo, fsz) in segs:
        if va <= addr < va + vsz:
            o = fo + (addr - va)
            return data[o:o + count].decode('utf8', 'replace')
    return None


def main():
    path, start, end = sys.argv[1], int(sys.argv[2], 16), int(sys.argv[3], 16)
    data, segs = load(path)
    off = vm2off(segs, start)
    code = data[off:vm2off(segs, end)]
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    # walk linearly; track per-block state
    adrp = {}
    ptr = None      # resolved data address for current block
    count = None     # running count accumulator
    disc = 0
    results = []     # (addr, ptr, count)
    cur_addr = None
    for insn in md.disasm(code, start):
        m, ops = insn.mnemonic, insn.op_str
        if m == 'adrp':
            reg = ops.split(',')[0].strip()
            try:
                adrp[reg] = int(ops.split('#')[1].strip(), 16)
            except Exception:
                pass
        elif m == 'add':
            parts = [p.strip() for p in ops.split(',')]
            if len(parts) == 3 and parts[1] in adrp:
                try:
                    imm = int(parts[2][1:].replace('0x', ''), 16) if parts[2].startswith('#0x') else int(parts[2][1:])
                except ValueError:
                    continue
                if parts[0] in adrp or (parts[0] != parts[1] and parts[0] in ('x0', 'x8', 'x9', 'x10', 'x11')):
                    # adrp-based pointer load (e.g. add x8, x8, #0x3f0)
                    ptr = adrp[parts[1]] + imm
                    cur_addr = insn.address
                    count = None
                    disc = 0
        elif m in ('mov', 'movk'):
            parts = [p.strip() for p in ops.split(',')]
            if len(parts) == 2 and parts[1].startswith('#'):
                try:
                    v = int(parts[1][1:].replace('0x', ''), 16) if parts[1].startswith('#0x') else int(parts[1][1:])
                except ValueError:
                    continue
                if m == 'mov':
                    count = v if v < 0x10000 else 0
                    if v >= 0x10000:
                        disc = v >> 48
                        count = v & 0xFFFFFFFFFFFF
                        if count >= 0x800000000000:
                            count = 0
                else:  # movk -> discriminator or count high bits
                    lsl = 'lsl' in ops
                    if lsl and v >= 0x1000:  # discriminator like 0xd000/0x1000
                        disc = v
                    elif lsl:
                        count |= (v << 16)
        elif m in ('sub',) and count is not None:
            parts = [p.strip() for p in ops.split(',')]
            if len(parts) == 3 and parts[2].startswith('#'):
                try:
                    imm = int(parts[2][1:].replace('0x', ''))
                except ValueError:
                    continue
                if parts[0] in ('x9', 'x12', 'x13', 'x14'):
                    count -= imm
        elif m == 'ret':
            if ptr is not None and count is not None and 0 < count < 2000:
                s = read_at(data, segs, ptr, count)
                results.append((cur_addr, ptr, count, s))
            ptr, count, disc = None, None, 0
    for a, p, c, s in results:
        print(f'{hex(a)}  ptr={hex(p)} count={c}  "{s}"')


if __name__ == '__main__':
    main()
