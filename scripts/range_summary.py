#!/usr/bin/env python3
"""Summarize a code region: ordered list of cstring refs and call targets.
Usage: python3 scripts/range_summary.py <macho> <start-hex> <end-hex>
Prints one line per interesting instruction, in address order:
  STR  <addr>  "the string"
  CALL <addr>  demangled-ish target
  IMMF <addr>  fmov immediate <double>
  IMMI <addr>  mov/movk imm <value>
"""
import sys, struct, bisect
import capstone

def load_macho(path):
    data = open(path, 'rb').read()
    ncmds = struct.unpack_from('<I', data, 16)[0]
    off = 32
    segs = []
    symoff = nsyms = stroff = strsize = 0
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from('<II', data, off)
        if cmd == 0x19:
            segname = data[off+8:off+24].split(b'\0')[0].decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<QQQQ', data, off+24)
            nsects = struct.unpack_from('<I', data, off+64)[0]
            so = off + 72
            for s in range(nsects):
                sectname = data[so:so+16].split(b'\0')[0].decode()
                saddr, ssize, soff = struct.unpack_from('<QQI', data, so+32)
                if sectname in ('__cstring', '__const', '__objc_methname'):
                    segs.append((f'{segname}.{sectname}', saddr, ssize, soff, ssize))
                so += 80
            segs.append((segname, vmaddr, vmsize, fileoff, filesize))
        elif cmd == 0x2:
            symoff, nsyms, stroff, strsize = struct.unpack_from('<IIII', data, off+8)
        off += cmdsize
    syms = {}
    for i in range(nsyms):
        e = symoff + i * 16
        n_strx, n_type, n_sect, n_desc, n_value = struct.unpack_from('<IBBHQ', data, e)
        if n_value == 0 or n_strx >= strsize:
            continue
        nm = data[stroff+n_strx:data.index(b'\0', stroff+n_strx)].decode('utf8', 'replace')
        if nm and not nm.startswith('l_'):
            syms.setdefault(n_value, nm)
    return data, segs, syms

def vm2off(segs, vm):
    for (nm, va, vsz, fo, fsz) in segs:
        if va <= vm < va + vsz:
            return fo + (vm - va)
    return None

def read_cstring(data, segs, addr):
    for (nm, va, vsz, fo, fsz) in segs:
        if nm.endswith('__cstring') and va <= addr < va + vsz:
            o = fo + (addr - va)
            end = data.index(b'\0', o)
            try:
                return data[o:end].decode('utf8')
            except UnicodeDecodeError:
                return None
    return None

def main():
    path, start, end = sys.argv[1], int(sys.argv[2], 16), int(sys.argv[3], 16)
    data, segs, syms = load_macho(path)
    off = vm2off(segs, start)
    endoff = vm2off(segs, end)
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    code = data[off:endoff]
    sorted_syms = sorted(syms.items())
    addrs = [a for a, _ in sorted_syms]

    def near(t):
        i = bisect.bisect_right(addrs, t) - 1
        if i >= 0 and t - addrs[i] < 0x400:
            return sorted_syms[i][1]
        return None

    adrp_vals = {}
    last_adrp = None
    out = []
    for insn in md.disasm(code, start):
        m = insn.mnemonic
        if m == 'adrp':
            op = insn.operands[1]
            if op.type == capstone.x86.X86_OP_IMM if False else op.type == 2:
                pass
            # arm64: adrp xd, #imm  (capstone gives target in op_str)
            try:
                dest = int(insn.op_str.split('#')[1].strip(), 16)
                reg = insn.op_str.split(',')[0].strip()
                adrp_vals[reg] = (insn.address, dest)
            except Exception:
                pass
        elif m == 'add' and adrp_vals:
            parts = [p.strip() for p in insn.op_str.split(',')]
            if len(parts) == 3 and parts[1] in adrp_vals and parts[2].startswith('#0x'):
                try:
                    imm = int(parts[2][1:], 16)
                except ValueError:
                    continue
                base_addr = adrp_vals[parts[1]][1] + imm
                s = read_cstring(data, segs, base_addr)
                if s and len(s) > 1:
                    out.append((insn.address, 'STR', repr(s)[:160]))
            elif len(parts) == 3 and parts[1] in adrp_vals and parts[2].startswith('#'):
                try:
                    imm = int(parts[2][1:])
                    base_addr = adrp_vals[parts[1]][1] + imm
                    s = read_cstring(data, segs, base_addr)
                    if s and len(s) > 1:
                        out.append((insn.address, 'STR', repr(s)[:160]))
                except ValueError:
                    continue
        elif m == 'ldr' and 'x16' in insn.op_str.split(',')[0]:
            pass
        elif m == 'bl':
            try:
                t = int(insn.op_str.strip().lstrip('#'), 16)
            except ValueError:
                continue
            nm = syms.get(t) or near(t)
            if nm:
                out.append((insn.address, 'CALL', nm[:150]))
        elif m in ('fmov', 'mov', 'movz', 'orr'):
            if 'd' in insn.op_str.split(',')[0] and ('#' in insn.op_str):
                out.append((insn.address, 'IMMF', insn.op_str[:60]))
    for a, kind, info in out:
        print(f'{kind:5} {hex(a)}  {info}')

if __name__ == '__main__':
    main()
