#!/usr/bin/env python3
"""Disassemble an address range and summarize: string refs, stub calls, API calls.
Usage: range_disas.py <macho> <start-hex> <end-hex>
"""
import sys, json, struct, bisect
import capstone

sys.path.insert(0, "scripts")
from deep_disas import load

def main():
    path, start, end = sys.argv[1], int(sys.argv[2], 16), int(sys.argv[3], 16)
    data, segs = load(path)
    # symbols
    off = 32
    ncmds = struct.unpack_from("<I", data, 16)[0]
    symoff = nsyms = stroff = 0
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == 0x2:
            symoff, nsyms, stroff, _ = struct.unpack_from("<IIII", data, off+8)
        off += cmdsize
    syms = {}
    nsyms = min(nsyms, (len(data) - symoff) // 16)
    for i in range(nsyms):
        e = symoff + i * 16
        n_value = struct.unpack_from("<Q", data, e+8)[0]
        if n_value == 0 or n_value < start or n_value > end + 0x8000:
            continue
        try:
            s = data[stroff+struct.unpack_from("<I", data, e)[0]:stroff+struct.unpack_from("<I", data, e)[0]+4096]
            nm = s[:s.index(b"\0")].decode(errors="replace")
        except ValueError:
            nm = ""
        if nm and not nm.startswith("l_"):
            syms.setdefault(n_value, nm)
    sorted_syms = sorted(syms.items())
    fx = json.load(open("analysis/FF_FIXUPS.json"))
    got = {int(k): v for k, v in fx["got"].items()}
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)

    def vm2off(va):
        for (nm, saddr, ssize, soff, fsz) in segs:
            if saddr <= va < saddr + ssize:
                return soff + (va - saddr)
        return None

    def read_cstr(va):
        for (nm, saddr, ssize, soff, _) in segs:
            if saddr <= va < saddr + ssize and nm.endswith("__cstring"):
                o = soff + (va - saddr)
                e2 = data.index(b"\0", o)
                return data[o:e2].decode(errors="replace")
        return None

    def near(t):
        i = bisect.bisect_right(sorted_syms, (t, "\uffff")) - 1
        if i >= 0:
            v, n = sorted_syms[i]
            if t - v < 0x1000:
                return n, t - v
        return None, 0

    def resolve_stub(t):
        o = vm2off(t)
        if o is None:
            return None
        regs = {}
        for ins in md.disasm(data[o:o+16], t):
            ops = ins.op_str.split(", ")
            if ins.mnemonic == "adrp":
                regs[ops[0]] = int(ops[1][1:], 16)
            elif ins.mnemonic == "ldr" and len(ops) >= 2 and ops[1].startswith("["):
                try:
                    inner = ops[1].strip("[]") + ("" if len(ops) < 3 else ", " + ops[2].rstrip("]"))
                    base, imm = inner.split(", ")
                    slot = regs[base] + int(imm[1:], 16)
                    if slot in got:
                        return got[slot]
                except Exception:
                    pass
            elif ins.mnemonic in ("br",):
                break
        return None

    o = vm2off(start)
    size = end - start
    code = data[o:o+size]
    adrp_vals = {}
    cur_fn = ""
    for ins in md.disasm(code, start):
        nm, offv = near(ins.address)
        if nm and offv == 0 and nm != cur_fn:
            cur_fn = nm
            print(f"\n### {nm} @ {ins.address:#x}")
        line = f"{ins.address:#x}  {ins.mnemonic:<8} {ins.op_str}"
        ops = ins.op_str.split(", ")
        if ins.mnemonic == "adrp":
            adrp_vals[ops[0]] = int(ops[1][1:], 16)
        elif ins.mnemonic == "add" and len(ops) == 3 and ops[2].startswith("#") and ops[1] in adrp_vals:
            target = adrp_vals[ops[1]] + int(ops[2][1:], 16)
            cs = read_cstr(target)
            if cs:
                print(f"{line}   ; STR {cs!r}")
                continue
        elif ins.mnemonic == "ldr" and len(ops) >= 2 and ops[1].startswith("["):
            try:
                inner = ops[1].strip("[]") + ("" if len(ops) < 3 else ", " + ops[2].rstrip("]"))
                base, imm = inner.split(", ")
                if base in adrp_vals:
                    target = adrp_vals[base] + int(imm[1:], 16)
                    cs = read_cstr(target)
                    if cs:
                        print(f"{line}   ; STRPTR {cs!r}")
            except Exception:
                pass
        elif ins.mnemonic == "bl":
            t = int(ins.op_str[1:], 16)
            stub = resolve_stub(t)
            if stub:
                d = stub
                if d.startswith("_$s"):
                    p = subprocess_demangle(d) if False else d
                print(f"{line}   ; {stub[:150]}")
            else:
                nm2, off2 = near(t)
                if nm2:
                    print(f"{line}   ; {nm2[:150]}{'+' + str(off2) if off2 else ''}")
            continue
        print(line)


def subprocess_demangle(x):
    return x


if __name__ == "__main__":
    main()
