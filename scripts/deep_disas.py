#!/usr/bin/env python3
"""Disassemble a set of functions and resolve:
- cstring references (adrp/add pairs into __cstring/__const)
- call targets (nearest symbol)
Usage: python3 scripts/deep_disas.py <macho> <mangled-substring> [more...]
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
            segname = data[off+8:off+24].split(b"\0")[0].decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off+24)
            nsects = struct.unpack_from("<I", data, off+64)[0]
            so = off + 72
            for s in range(nsects):
                sectname = data[so:so+16].split(b"\0")[0].decode()
                saddr, ssize, soff = struct.unpack_from("<QQI", data, so+32)
                if sectname in ("__cstring", "__const", "__objc_methname"):
                    segs.append((f"{segname}.{sectname}", saddr, ssize, soff, ssize))
                so += 80
            if segname == "__TEXT":
                segs.append(("__TEXT", vmaddr, vmsize, fileoff, filesize))
        elif cmd == LC_SYMTAB:
            symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, off+4)
        off += cmdsize
    return data, segs


def main():
    path = sys.argv[1]
    needles = sys.argv[2:]
    data, segs = load(path)
    # symbol table
    off = 32
    ncmds = struct.unpack_from("<I", data, 16)[0]
    symoff = nsyms = stroff = 0
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == LC_SYMTAB:
            symoff, nsyms, stroff, _ = struct.unpack_from("<IIII", data, off+8)
        off += cmdsize
    syms = {}
    nsyms = min(nsyms, (len(data) - symoff) // 16)  # clamp to file size
    for i in range(nsyms):
        e = symoff + i * 16
        n_value = struct.unpack_from("<Q", data, e+8)[0]
        if n_value == 0: continue
        n_strx = struct.unpack_from("<I", data, e)[0]
        try:
            s = data[stroff+n_strx:stroff+n_strx+4096]
            nm = s[:s.index(b"\0")].decode(errors="replace") if n_strx else ""
        except ValueError:
            nm = ""
        if nm:
            syms.setdefault(n_value, nm)
    sorted_syms = sorted(syms.items())
    import bisect
    def near(t):
        i = bisect.bisect_right(sorted_syms, (t, "\uffff")) - 1
        if i >= 0:
            v, n = sorted_syms[i]
            if t - v < 0x8000:
                return f"{n}+{t-v}"
        return hex(t)
    def sectof(va):
        for (nm, saddr, ssize, soff, _) in segs:
            if saddr <= va < saddr + ssize and not nm.startswith("__TEXT"):
                return nm
        return None
    def read_cstr(va):
        for (nm, saddr, ssize, soff, _) in segs:
            if saddr <= va < saddr + ssize and nm.endswith("__cstring"):
                o = soff + (va - saddr)
                end = data.index(b"\0", o)
                return data[o:end].decode(errors="replace")
        return None
    def vm2off(va):
        for (nm, saddr, ssize, soff, fsz) in segs:
            if saddr <= va < saddr + ssize:
                return soff + (va - saddr)
        return None

    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    # GOT map for stub resolution (from parse_fixups.py output)
    got = {}
    try:
        import json
        fx = json.load(open("analysis/FF_FIXUPS.json"))
        got = {int(k): v for k, v in fx["got"].items()}
    except Exception:
        pass

    def resolve_bl(t):
        # if the target is a stub (br through a GOT slot), resolve it
        o = vm2off(t)
        if o is not None:
            insns = list(md.disasm(data[o:o+16], t))
            regs = {}
            for ins in insns:
                ops = ins.op_str.split(", ")
                if ins.mnemonic == "adrp":
                    regs[ops[0]] = int(ops[1][1:], 16)
                elif ins.mnemonic == "ldr" and len(ops) >= 2 and ops[1].startswith("["):
                    try:
                        inner = ops[1].strip("[]") + ("" if len(ops) < 3 else ", " + ops[2].rstrip("]"))
                        base, imm = inner.split(", ")
                        if base in regs and imm.startswith("#"):
                            slot = regs[base] + int(imm[1:], 16)
                            if slot in got:
                                return got[slot]
                    except (ValueError, IndexError):
                        pass
                elif ins.mnemonic in ("br", "braa"):
                    break
        return None

    for needle in needles:
        hits = [(va, nm) for va, nm in syms.items() if needle in nm]
        for va, nm in sorted(hits)[:1]:
            print(f"\n===== {nm} @ {hex(va)} =====")
            o = vm2off(va)
            code = data[o:o+2400]
            adrp_vals = {}
            mov_imm = {}
            for ins in md.disasm(code, va):
                line = f"{ins.address:#x}  {ins.mnemonic:<8} {ins.op_str}"
                ops = ins.op_str.split(", ")
                if ins.mnemonic == "adrp":
                    reg, imm = ops[0], int(ops[1][1:], 16)
                    adrp_vals[reg] = imm
                elif ins.mnemonic == "add" and len(ops) == 3 and ops[2].startswith("#"):
                    reg, src, imm = ops
                    if src in adrp_vals and imm.startswith("#0x"):
                        target = adrp_vals[src] + int(imm[1:], 16)
                        s = sectof(target)
                        cs = read_cstr(target)
                        line += f"   ; {s or '?'} {hex(target)}" + (f" {cs!r}" if cs else "")
                elif ins.mnemonic == "ldr" and len(ops) >= 2 and ops[1].startswith("["):
                    # ldr Xn, [Xm, #imm]
                    try:
                        inner = ops[1].strip("[]") + ("" if len(ops) < 3 else ", " + ops[2].rstrip("]"))
                        base, imm = inner.split(", ")
                        if base in adrp_vals:
                            target = adrp_vals[base] + int(imm[1:], 16)
                            s = sectof(target)
                            if s and not s.startswith("__TEXT"):
                                line += f"   ; {s} {hex(target)}"
                    except (IndexError, ValueError):
                        pass
                elif ins.mnemonic in ("bl", "b") and ins.op_str.startswith("#"):
                    t = int(ins.op_str[1:], 16)
                    stub = resolve_bl(t)
                    near_s = near(t)
                    if stub and ("__initializeAvailabilityCheck" in near_s or near_s == hex(t)):
                        line += f"   ; STUB→ {stub}"
                    else:
                        line += f"   ; {near_s}"
                elif ins.mnemonic in ("mov", "movz") and len(ops) == 2 and ops[1].startswith("#"):
                    # small-string: collect immediates
                    mov_imm[ops[0]] = int(ops[1][1:], 16)
                    line += f"   ; imm={hex(int(ops[1][1:],16))}"
                print(line)


if __name__ == "__main__":
    main()
