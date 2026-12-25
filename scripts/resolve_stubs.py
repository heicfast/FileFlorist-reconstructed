#!/usr/bin/env python3
"""Resolve stub addresses (adrp/ldr/br pattern) to imported symbol names.
Usage: resolve_stubs.py <macho> <fixups.json> addr1 addr2 ...
"""
import sys, struct
import capstone

def load_macho(path):
    data = open(path, "rb").read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    segs = []
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == 0x19:  # LC_SEGMENT_64
            name = data[off+8:off+24].split(b"\0")[0].decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off+24)
            segs.append((name, vmaddr, vmsize, fileoff, filesize))
        off += cmdsize
    return data, segs

def vm2off(segs, vm):
    for (nm, va, vsz, fo, fsz) in segs:
        if va <= vm < va + vsz:
            return fo + (vm - va)
    return None

def demangle(m):
    import subprocess
    if not m.startswith('_$s'): return m
    try:
        r = subprocess.run(['swift-demangle', '-s', m], capture_output=True, text=True, timeout=5)
        return r.stdout.strip() or m
    except Exception:
        return m

def main():
    path, fixups = sys.argv[1], sys.argv[2]
    addrs = [int(a, 16) for a in sys.argv[3:]]
    import json
    fx = json.load(open(fixups))
    got = {int(k): v for k, v in fx['got'].items()}
    data, segs = load_macho(path)
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    for a in addrs:
        off = vm2off(segs, a)
        if off is None:
            print(hex(a), 'not mapped'); continue
        code = data[off:off+16]
        insns = list(md.disasm(code, a))
        gotaddr = None
        # pattern: adrp x16, page ; ldr x16, [x16, #off] ; br x16  OR ldr x16, [pc-relative]
        regs = {}
        for ins in insns[:3]:
            if ins.mnemonic == 'adrp':
                dest = ins.op_str.split(', ')[0]
                imm = int(ins.op_str.split(', ')[1].replace('#', ''), 16)
                regs[dest] = imm
            elif ins.mnemonic == 'ldr':
                parts = ins.op_str.split(', ', 1)
                if len(parts) == 2 and parts[1].startswith('['):
                    inner = parts[1].strip('[]')
                    pieces = [p.strip().lstrip('#') for p in inner.split(',')]
                    base = pieces[0]
                    offv = int(pieces[1], 16) if len(pieces) > 1 and pieces[1].startswith('0x') else 0
                    if base in regs:
                        gotaddr = regs[base] + offv
                elif len(parts) == 2 and parts[1].startswith('#'):
                    gotaddr = int(parts[1].lstrip('#'), 16)
        name = got.get(gotaddr) if gotaddr else None
        print(f"{a:#x}  GOT {[hex(gotaddr) if gotaddr else None]}  -> {demangle(name) if name else 'UNKNOWN'}")

if __name__ == "__main__":
    main()
