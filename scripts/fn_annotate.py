#!/usr/bin/env python3
"""Disassemble a function (by mangled-name substring) and ALL closures that
share its mangled-name prefix, annotating every adrp/add pair that lands in
__cstring with the actual string content. Usage:
   fn_annotate.py <macho> <mangled-substring> [--full]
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
            sects = []
            so = off + 72
            nsects = struct.unpack_from("<I", data, off+64)[0]
            for s in range(nsects):
                sn = data[so:so+16].split(b"\0")[0].decode()
                saddr, ssize, soff2 = struct.unpack_from("<QQI", data, so+32)
                sects.append((sn, saddr, ssize, soff2))
                so += 80
            segs.append((name, vmaddr, vmsize, fileoff, filesize, sects))
        elif cmd == LC_SYMTAB:
            symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, off+8)
        off += cmdsize
    syms = {}
    order = []
    for i in range(nsyms):
        e = symoff + i * 16
        raw = data[e:e+16]
        n_strx = struct.unpack_from("<I", raw, 0)[0]
        n_value = struct.unpack_from("<Q", raw, 8)[0]
        if n_value == 0: continue
        nm = data[stroff+n_strx:data.index(b"\0", stroff+n_strx)].decode()
        if nm and not nm.startswith("l_"):
            if n_value not in syms:
                order.append(n_value)
            syms.setdefault(n_value, []).append(nm)
    return data, segs, syms, order

def cstr_at(data, segs, addr):
    for name, vmaddr, vmsize, fileoff, filesize, sects in segs:
        for sn, saddr, ssize, soff2 in sects:
            if sn in ("__cstring", "__const") and saddr <= addr < saddr + ssize:
                o = soff2 + (addr - saddr)
                end = data.index(b"\0", o)
                raw = data[o:end]
                if len(raw) > 200: return None
                try:
                    return raw.decode("utf-8")
                except UnicodeDecodeError:
                    return None
    return None

def vm2off(segs, addr):
    for name, vmaddr, vmsize, fileoff, filesize, sects in segs:
        if vmaddr <= addr < vmaddr + vmsize:
            return fileoff + (addr - vmaddr)
    return None

def main():
    path, sub = sys.argv[1], sys.argv[2]
    full = "--full" in sys.argv
    data, segs, syms, order = load(path)
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = False

    # all symbols starting with the mangled prefix (function + its closures)
    targets = []
    for addr, names in sorted(((a, n) for a, n in syms.items())):
        for nm in names:
            if sub in nm:
                targets.append((addr, nm))
                break
    targets.sort()
    print(f"# {len(targets)} symbol(s) matching {sub!r}")
    for addr, nm in targets:
        print(f"== {nm[:150]} 0x{addr:x}")

    for addr, nm in targets:
        # function extent: next symbol address
        i = order.index(addr) if addr in order else None
        nxt = order[i+1] if i is not None and i+1 < len(order) else addr + 0x400
        end = min(nxt, addr + (0x3000 if full else 0x800))
        print(f"\n===== {nm.split('(')[0][-90:]} @ 0x{addr:x}..0x{end:x} =====")
        o1 = vm2off(segs, addr); o2 = vm2off(segs, end)
        code = data[o1: o2] if o1 is not None and o2 is not None else b''
        regs = {}
        for ins in md.disasm(code, addr):
            line = f"0x{ins.address:x}  {ins.mnemonic:8s} {ins.op_str}"
            ann = ""
            if ins.mnemonic in ("adrp",):
                rd = ins.op_str.split(",")[0]
                regs[rd] = int(ins.op_str.split("#")[1], 16)
            elif ins.mnemonic == "add" and "#" in ins.op_str:
                parts = [p.strip() for p in ins.op_str.split(",")]
                if len(parts) == 3 and parts[0] in regs and parts[2].startswith("#"):
                    imm = int(parts[2][1:], 16) if parts[2].startswith("#0x") else int(parts[2][1:])
                    full_addr = regs[parts[0]] + imm
                    s = cstr_at(data, segs, full_addr)
                    if s is not None:
                        ann = f"   ; 0x{full_addr:x} \"{s[:120]}\""
            elif ins.mnemonic == "bl":
                try:
                    t = int(ins.op_str.replace("#", ""), 16)
                    if t in syms:
                        ann = f"   ; {syms[t][0].split('(')[0][:100]}"
                except ValueError:
                    pass
            print(line + ann)

if __name__ == "__main__":
    main()
