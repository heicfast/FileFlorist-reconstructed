#!/usr/bin/env python3
"""Disassemble a function region of a Mach-O arm64 binary by symbol name.
Usage: disas_fn.py <macho> <symbol-substring> [context-bytes]
Prints disassembly + resolves adrp/add pairs to section names and bl targets
(via the symbol table) to recover immediate constants at call sites.
"""
import sys, struct
import capstone

LC_SEGMENT_64 = 0x19
LC_SYMTAB = 0x2

def load(path):
    data = open(path, "rb").read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    segs = []
    symoff = nsyms = stroff = strsize = 0
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == LC_SEGMENT_64:
            name = data[off+8:off+24].split(b"\0")[0].decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off+24)
            segs.append((name, vmaddr, vmsize, fileoff, filesize))
        elif cmd == LC_SYMTAB:
            symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, off+8)
        off += cmdsize
    # symbols
    syms = {}
    for i in range(nsyms):
        e = symoff + i * 16
        # nlist_64: n_strx u32, n_type u8, n_sect u8, n_desc u16, n_value u64
        raw = data[e:e+16]
        n_strx = struct.unpack_from("<I", raw, 0)[0]
        n_value = struct.unpack_from("<Q", raw, 8)[0]
        if n_value == 0: continue
        nm = data[stroff+n_strx:data.index(b"\0", stroff+n_strx)].decode()
        if nm and not nm.startswith("l_"):
            syms.setdefault(n_value, nm)
    return data, segs, syms

def vm2off(segs, vm):
    for (nm, va, vsz, fo, fsz) in segs:
        if va <= vm < va + vsz:
            return fo + (vm - va)
    return None

def main():
    path = sys.argv[1]
    needle = sys.argv[2]
    ctx = int(sys.argv[3]) if len(sys.argv) > 3 else 400
    data, segs, syms = load(path)
    # find symbol
    hits = [(va, nm) for va, nm in syms.items() if needle in nm]
    if not hits:
        print("no symbol matching", needle); return
    va, nm = sorted(hits)[0]
    print("==", nm, hex(va))
    off = vm2off(segs, va)
    if off is None:
        print("no mapping"); return
    code = data[off:off+ctx]
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = False
    # nearest symbol resolver
    sorted_syms = sorted(syms.items())
    import bisect
    def near(t):
        i = bisect.bisect_right(sorted_syms, (t, "\xff")) - 1
        if i >= 0:
            v, n = sorted_syms[i]
            return f"{n}+{t-v}"
        return hex(t)
    for ins in md.disasm(code, va):
        line = f"{ins.address:#x}  {ins.mnemonic:<8} {ins.op_str}"
        # annotate bl/b targets
        if ins.mnemonic in ("bl", "b") and ins.op_str.startswith("#"):
            t = int(ins.op_str[1:], 16)
            line += f"   ; {near(t)}"
        print(line)

if __name__ == "__main__":
    main()
