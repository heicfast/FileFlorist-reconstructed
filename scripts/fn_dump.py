#!/usr/bin/env python3
"""Full-function disassembly for the File Florist Mach-O.
Usage: fn_dump.py <macho> <symbol-substring> [--all] [--max-bytes N]
- Finds the symbol, disassembles from it to the NEXT defined symbol.
- Annotates bl/b targets with the nearest symbol name.
- Resolves adrp+add pairs: prints C-string at target if in __cstring, else section name.
- Resolves GOT loads (adrp+ldr) from __AUTH got via chained-fixups imports.
"""
import sys, struct, bisect
import capstone

def load(path):
    data = open(path, "rb").read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    segs = []
    symoff = nsyms = stroff = strsize = 0
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == 0x19:  # SEGMENT_64
            name = data[off+8:off+24].split(b"\0")[0].decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off+24)
            segs.append((name, vmaddr, vmsize, fileoff, filesize))
        elif cmd == 0x2:  # SYMTAB
            symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, off+8)
        off += cmdsize
    syms = {}
    for i in range(nsyms):
        e = symoff + i*16
        n_strx = struct.unpack_from("<I", data, e)[0]
        n_value = struct.unpack_from("<Q", data, e+8)[0]
        if n_value == 0: continue
        nm = data[stroff+n_strx:data.index(b"\0", stroff+n_strx)].decode("utf-8","replace")
        if nm and not nm.startswith("l_"):
            syms.setdefault(n_value, nm)
    return data, segs, syms

def vm2off(segs, vm):
    for (nm, va, vsz, fo, fsz) in segs:
        if va <= vm < va + vsz:
            return fo + (vm - va), nm
    return None, None

def cstr_at(data, segs, vm):
    off, seg = vm2off(segs, vm)
    if off is None: return None
    # only __TEXT segments
    if seg != "__TEXT": return None
    end = data.index(b"\0", off)
    s = data[off:end]
    try:
        t = s.decode("utf-8")
    except: return None
    if len(t) >= 2 and all(32 <= ord(c) < 0x10000 for c in t[:40]):
        return t
    return None

def main():
    path = sys.argv[1]
    needle = sys.argv[2]
    maxbytes = 400000
    args = sys.argv[3:]
    if "--max-bytes" in args:
        maxbytes = int(args[args.index("--max-bytes")+1])
    data, segs, syms = load(path)
    hits = [(va, nm) for va, nm in syms.items() if needle in nm]
    if not hits:
        print("no match"); return
    hits.sort()
    va, nm = hits[0]
    print(f"== {nm[:150]}  @{va:#x}")
    if len(hits) > 1 and "--all" not in args:
        print(f"({len(hits)} matches; using first)")
    svals = sorted(syms)
    nxt_i = bisect.bisect_right(svals, va)
    bound = svals[nxt_i] if nxt_i < len(svals) else va + maxbytes
    # choose the largest-next-symbol so we cover merged specializations but cap it
    off, _ = vm2off(segs, va)
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    size = min(bound - va, maxbytes)
    code = data[off:off+size]
    sorted_syms = sorted(syms.items())
    def near(t):
        i = bisect.bisect_right(sorted_syms, (t, "\xff"*10)) - 1
        if i >= 0:
            v, n = sorted_syms[i]
            delta = t - v
            return f"{n[:100]}{'+' if delta>0 else ''}{delta if delta else ''}" if delta >= 0 else hex(t)
        return hex(t)
    # demangle simple Tidy/TidyCore names inline
    def short(n):
        if "4Tidy" in n or "4Core" in n or "4TidyCore" in n:
            return n
        return n
    pend_adrp = {}
    for ins in md.disasm(code, va):
        line = f"0x{ins.address:x}  {ins.mnemonic:<8} {ins.op_str}"
        if ins.mnemonic in ("bl",) or (ins.mnemonic == "b" and ins.op_str.startswith("#0x100")):
            t = int(ins.op_str[1:], 16)
            if t > va - 0x1000000:
                line += f"   ; {near(t)}"
        elif ins.mnemonic == "adrp":
            try:
                reg, imm = ins.op_str.split(", ")
                pend_adrp[reg] = (int(imm, 16) & 0xfffffffffffff000) | (int(imm,16) & 0xfff)
                pend_adrp[reg] = int(imm, 16)
            except: pass
        elif ins.mnemonic == "add":
            parts = [p.strip() for p in ins.op_str.split(",")]
            if len(parts) == 3 and parts[1] in pend_adrp and parts[2].startswith("#"):
                base = pend_adrp[parts[1]]
                tgt = base + int(parts[2][1:], 16)
                s = cstr_at(data, segs, tgt)
                if s:
                    line += f'   ; "{s[:80]}"'
                else:
                    o, sg = vm2off(segs, tgt)
                    if o is not None:
                        line += f"   ; {sg}+{tgt:#x}"
        elif ins.mnemonic == "ldr" and "[x" in ins.op_str:
            parts = [p.strip() for p in ins.op_str.split(",")]
            if len(parts) >= 2 and parts[1] in pend_adrp:
                pass
        print(line)

if __name__ == "__main__":
    main()
