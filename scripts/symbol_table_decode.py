#!/usr/bin/env python3
"""Decode FileCategory.symbol jump-table strings from the original binary.
Each case block returns a Swift String: either small-string (x0,x1 immediates)
or literal (x0 count + x1 pointer to cstring)."""
import struct, capstone

BIN = "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"
data = open(BIN, "rb").read()

ncmds = struct.unpack_from("<I", data, 16)[0]
off = 32
secs = []
for _ in range(ncmds):
    cmd, cmdsize = struct.unpack_from("<II", data, off)
    if cmd == 0x19:
        nsects = struct.unpack_from("<I", data, off + 64)[0]
        so = off + 72
        for _ in range(nsects):
            sect = data[so:so+80]
            saddr, ssize, soff2 = struct.unpack_from("<QQI", sect, 32)
            secs.append((saddr, ssize, soff2))
            so += 80
    off += cmdsize

def v2o(addr):
    for saddr, ssize, soff2 in secs:
        if saddr <= addr < saddr + ssize:
            return soff2 + (addr - saddr)
    return None

def cstr_at(addr):
    o = v2o(addr)
    if o is None:
        return None
    e = data.index(b"\0", o)
    return data[o:e].decode('utf-8', 'replace')

md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)


def block_string(target, seen=()):
    """Execute the tiny block symbolically until ret; return Swift String."""
    if target in seen:
        return None
    seen = seen + (target,)
    fo = v2o(target)
    code = data[fo:fo+140]
    x0 = 0; x1 = 0
    regs = {}
    for ins in md.disasm(code, target):
        m, op = ins.mnemonic, ins.op_str
        if m == 'ret':
            # Swift String representation
            cnt_hi = x1 >> 56
            if (cnt_hi & 0xE0) == 0xE0:          # small string
                n = cnt_hi & 0x0F
                raw = x0.to_bytes(8, 'little') + (x1 & 0x00FFFFFFFFFFFFFF).to_bytes(8, 'little')
                return raw[:n].decode('ascii', 'replace')
            if (x0 >> 56) == 0xD0:              # literal: count in x0 low byte, ptr in x1
                n = x0 & 0xFF
                ptr = (x1 & 0x7FFFFFFFFFFFFFFF) + 0x20   # stored as (ptr-32)|hi-bit
                s = cstr_at(ptr)
                if s:
                    return s[:n] if n <= len(s) else s
                return None
            return None
        if m == 'b':
            tgt = int(op.strip('#'), 16)
            return block_string(tgt, seen)
        if m == 'adrp':
            r, imm = op.split(', #')
            regs[r.strip()] = int(imm, 16)
        elif m in ('add', 'sub') and len(op.split(', ')) == 3:
            parts = [p.strip() for p in op.split(', ')]
            dst, src = parts[0], parts[1]
            imm_s = parts[2].split('#')[-1].strip(' ?')
            try:
                imm = int(imm_s, 16) if imm_s.startswith('0x') else int(imm_s)
            except ValueError:
                continue
            base = regs.get(src, 0)
            val = base + imm if m == 'add' else base - imm
            if dst == 'x0': x0 = val
            elif dst == 'x1': x1 = val | (1 << 63) if src != 'x1' else val
            else: regs[dst] = val
        elif m == 'orr' and len(op.split(', ')) == 3:
            parts = [p.strip() for p in op.split(', ')]
            dst, src = parts[0], parts[1]
            imm = int(parts[2].split('#')[-1].split()[0], 16)
            val = regs.get(src, 0) | imm
            if dst == 'x1': x1 = val
            elif dst == 'x0': x0 = val
            else: regs[dst] = val
        elif m == 'mov':
            if op.startswith('x0, #0x'):
                x0 = int(op.split(', #0x')[1].split()[0], 16)
            elif op.startswith('x1, #0x'):
                x1 = int(op.split(', #0x')[1].split()[0], 16)
            elif op.startswith('x1, #-0x'):
                x1 = int(op.split(', #-0x')[1].split()[0], 16)
            else:
                parts = [p.strip() for p in op.split(', ')]
                if len(parts) == 2 and parts[1] in regs:
                    if parts[0] == 'x1': x1 = regs[parts[1]]
                    elif parts[0] == 'x0': x0 = regs[parts[1]]
                    else: regs[parts[0]] = regs[parts[1]]
        elif m == 'movk':
            parts = op.split(', ')
            r = parts[0].strip()
            try:
                imm = int(parts[1].split('#')[1].split()[0], 16)
            except (IndexError, ValueError):
                continue
            lsl = 0
            if 'lsl #48' in op: lsl = 48
            elif 'lsl #32' in op: lsl = 32
            elif 'lsl #16' in op: lsl = 16
            cur = x0 if r == 'x0' else (x1 if r == 'x1' else regs.get(r, 0))
            val = cur | (imm << lsl)
            if r == 'x0': x0 = val
            elif r == 'x1': x1 = val
            else: regs[r] = val
    return None


if __name__ == '__main__':
    table = 0x100613e00
    base = 0x1002e2f50
    CASES = ["invoice", "receipt", "bankStatement", "taxDocument", "contract", "idDocument",
             "ticket", "resume", "studyMaterial", "document", "screenshot", "photo", "graphic",
             "spreadsheet", "presentation", "ebook", "installer", "archive", "audio", "video",
             "code", "other"]
    for i, case in enumerate(CASES):
        to = v2o(table + i)
        w = data[to]
        target = base + (w << 2)
        s = block_string(target)
        print(f"{case:14s} = {s!r}")
