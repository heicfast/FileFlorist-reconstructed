#!/usr/bin/env python3
"""Find every NSUserDefaults read/write site and decode the small-string key
passed as the SECOND ObjC argument (x2 = key NSString).
Usage: defaults_keys.py <macho>
"""
import sys, struct
import capstone

def load(path):
    data = open(path, 'rb').read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    segs = []
    symoff = nsyms = stroff = strsize = 0
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == 0x19:
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off+24)
            segs.append((vmaddr, vmsize, fileoff))
        elif cmd == 0x2:
            symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, off+8)
        off += cmdsize
    syms = {}
    for i in range(nsyms):
        e = symoff + i * 16
        n_value = struct.unpack_from("<Q", data, e+8)[0]
        if n_value == 0:
            continue
        n_strx = struct.unpack_from("<I", data, e)[0]
        nm = data[stroff+n_strx:data.index(b'\0', stroff+n_strx)].decode(errors='replace')
        syms.setdefault(n_value, nm)
    return data, segs, syms

def vm2off(segs, vm):
    for va, vs, fo in segs:
        if va <= vm < va+vs:
            return fo + (vm - va)
    return None

DEFAULTS_STUBS = {
    0x1005fbac0: 'boolForKey', 0x1005fc060: 'dataForKey', 0x1005fd440: 'objectForKey',
    0x1005fd9c0: 'removeObjectForKey', 0x1005fdfe0: 'setBool:forKey', 0x1005fe320: 'setDouble:forKey',
    0x1005fe6e0: 'setInteger:forKey', 0x1005fe9a0: 'setObject:forKey', 0x1005ff440: 'stringForKey',
}

def main():
    data, segs, syms = load(sys.argv[1])
    # decode all __text
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.skipdata = True
    start, end = 0x100004000, 0x1004b8000   # whole code
    o = vm2off(segs, start)
    regs = {}
    results = []
    dis = md.disasm(data[o:o+(end-start)], start)
    for ins in dis:
        op = ins.op_str
        if ins.mnemonic in ('mov','movz') and op.startswith('x'):
            parts = [p.strip() for p in op.split(',')]
            if len(parts) == 2 and parts[0].startswith('x') and parts[1].startswith('#0x'):
                try:
                    regs[parts[0]] = int(parts[1][1:], 16)
                except ValueError:
                    pass
            elif len(parts) == 2 and parts[1] in regs:
                regs[parts[0]] = regs[parts[1]]
        elif ins.mnemonic == 'movk' and 'lsl #' in op:
            parts = [p.strip() for p in op.split(',')]
            try:
                v = int(parts[1].replace('#0x','').split()[0], 16)
                sh = int(op.split('lsl #')[1].split()[0].rstrip(']'))
            except (ValueError, IndexError):
                continue
            if parts[0].startswith('x'):
                regs[parts[0]] = regs.get(parts[0], 0) | (v << sh)
        elif ins.mnemonic == 'bl' and op.startswith('#'):
            try:
                tgt = int(op[1:], 16)
            except ValueError:
                continue
            if tgt in DEFAULTS_STUBS:
                name = DEFAULTS_STUBS[tgt]
                # key is in x2 as NSString; source Swift string may be (x0,x1) pair before bridging
                for hi, lo in ((0,1),(1,2)):
                    rhi, rlo = f'x{hi}', f'x{lo}'
                    if rhi in regs and rlo in regs:
                        b = regs[rhi].to_bytes(8,'little') + regs[rlo].to_bytes(8,'little')
                        cnt = b[15] & 0x0F
                        if 0 < cnt <= 15:
                            try:
                                s = b[:cnt].decode()
                            except UnicodeDecodeError:
                                continue
                            if all(32 <= ord(c) < 127 for c in s):
                                results.append((ins.address, name, s))
                regs.clear()
    seen = set()
    for a, name, s in results:
        if (name, s) in seen:
            continue
        seen.add((name, s))
        print(f"{a:#x}  {name:22} {s!r}")

if __name__ == '__main__':
    main()
