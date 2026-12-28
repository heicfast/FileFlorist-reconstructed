#!/usr/bin/env python3
"""Scan an arm64 range for Swift small-strings (mov/movk register pairs) and
print each reconstructed string at its use site (bridgeToObjectiveC etc.)."""
import sys, struct
import capstone

def load(path):
    data = open(path, 'rb').read()
    ncmds = struct.unpack_from('<I', data, 16)[0]
    off = 32
    segs = []
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from('<II', data, off)
        if cmd == 0x19:
            name = data[off+8:off+24].split(b'\0')[0].decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<QQQQ', data, off+24)
            segs.append((name, vmaddr, vmsize, fileoff))
        off += cmdsize
    return data, segs

def vm2off(segs, vm):
    for nm, va, vs, fo in segs:
        if va <= vm < va + vs:
            return fo + (vm - va)
    return None

def str_from_words(w0, w1):
    """Decode a 16-byte Swift small string: (raw0, raw1)."""
    b = w0.to_bytes(8, 'little') + w1.to_bytes(8, 'little')
    cnt = b[15] & 0x0F
    if 0 < cnt <= 15:
        try:
            return b[:cnt].decode('utf-8')
        except UnicodeDecodeError:
            return None
    return None

def main():
    path, start, end = sys.argv[1], int(sys.argv[2], 16), int(sys.argv[3], 16)
    data, segs = load(path)
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.skipdata = True
    o = vm2off(segs, start)
    regs = {}
    results = []
    for ins in md.disasm(data[o:o + (end - start)], start):
        op = ins.op_str
        if ins.mnemonic == 'mov' and op.startswith('x'):
            parts = [p.strip() for p in op.split(',')]
            if len(parts) == 2 and parts[0].startswith('x') and parts[1].startswith('#0x'):
                try:
                    regs[parts[0]] = int(parts[1][1:], 16)
                except ValueError:
                    pass
        elif ins.mnemonic == 'movk' and 'lsl #' in op:
            parts = [p.strip() for p in op.split(',')]
            if len(parts) >= 3 and parts[0].startswith('x'):
                try:
                    v = int(parts[1].replace('#0x', '').split()[0], 16)
                except (ValueError, IndexError):
                    continue
                sh = int(op.split('lsl #')[1].split()[0].rstrip(']') if 'lsl #' in op else '0')
                regs[parts[0]] = regs.get(parts[0], 0) | (v << sh)
        elif ins.mnemonic == 'bl' and op.startswith('#'):
            # use-site: registers x0/x1 (or x1/x2, x2/x3 as key/args)
            for hi, lo in ((0, 1), (1, 2), (2, 3)):
                rhi, rlo = f'x{hi}', f'x{lo}'
                if rhi in regs and rlo in regs:
                    s = str_from_words(regs[rhi], regs[rlo])
                    if s and s.strip() and all(32 <= ord(c) < 127 for c in s):
                        results.append((ins.address, s, f"({rhi},{rlo})"))
        elif ins.mnemonic == 'mov' and ' x0,' in ' ' + op:
            pass
    seen = set()
    for a, s, pair in results:
        key = (s, a)
        if key in seen:
            continue
        seen.add(key)
        print(f"{a:#x}  {s!r}  [{pair}]")

if __name__ == '__main__':
    main()
