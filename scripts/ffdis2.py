#!/usr/bin/env python3
"""Self-contained disassembler for the original File Florist arm64 binary.

Usage: python3 -I ffdis2.py 0xADDR [len_bytes] [--bin PATH] [--raw]
   Resolves every bl/b target to its symbol (demangled via the line-parallel
   analysis/ffmain_symbols.txt <-> ffmain_demangled.txt pair), annotates ADRP+ADD
   string loads when the target lands in __cstring/__const, and prints fmov/mov
   immediates so float constants are readable.
"""
import sys, struct, bisect, os
import capstone

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("FF_REPO") or os.path.join(os.path.dirname(HERE), "repo")
BIN_DEFAULT = os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist")

def load(binpath):
    data = open(binpath, "rb").read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    segs, sects = [], []
    symoff = nsyms = stroff = 0
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == 0x19:
            name = data[off+8:off+24].split(b"\0")[0].decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off+24)
            segs.append((name, vmaddr, vmsize, fileoff, filesize))
            nsects = struct.unpack_from("<I", data, off+64)[0]
            so = off + 72
            for _s in range(nsects):
                sectname = data[so:so+16].split(b"\0")[0].decode()
                segname = data[so+16:so+32].split(b"\0")[0].decode()
                addr, size = struct.unpack_from("<QQ", data, so+32)
                offset = struct.unpack_from("<I", data, so+48)[0]
                sects.append((segname, sectname, addr, size, offset))
                so += 80
        elif cmd == 0x2:
            symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, off+8)
        off += cmdsize
    syms = []
    for i in range(nsyms):
        e = symoff + i * 16
        n_strx, n_type, n_sect, n_desc, n_value = struct.unpack_from("<IBBHQ", data, e)
        if n_value == 0 or (n_type & 0x0e) == 0:  # stab or undefined
            continue
        end = data.index(b"\0", stroff + n_strx)
        syms.append((n_value, data[stroff+n_strx:end].decode("utf8", "replace")))
    syms.sort()
    return data, segs, sects, syms

_dem = None
def demangled(name):
    global _dem
    if _dem is None:
        _dem = {}
        try:
            ms = open(os.path.join(ROOT, "analysis/ffmain_symbols.txt"), encoding="utf8", errors="replace").read().split("\n")
            ds = open(os.path.join(ROOT, "analysis/ffmain_demangled.txt"), encoding="utf8", errors="replace").read().split("\n")
            for m, d in zip(ms, ds):
                if m and m not in _dem:
                    _dem[m] = d
        except OSError:
            pass
    return _dem.get(name, name)

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    binpath = BIN_DEFAULT
    for i, a in enumerate(sys.argv):
        if a == "--bin" and i + 1 < len(sys.argv):
            binpath = sys.argv[i + 1]
    addr = int(args[0], 16)
    size = int(args[1], 0) if len(args) > 1 else 160
    data, segs, sects, syms = load(binpath)
    addrs = [s[0] for s in syms]
    def sym(a):
        i = bisect.bisect_right(addrs, a) - 1
        if i < 0:
            return None
        sa, sn = syms[i]
        return (sa, sn, a - sa)
    def vm2off(a):
        for name, vmaddr, vmsize, fileoff, filesize in segs:
            if vmaddr <= a < vmaddr + vmsize:
                return fileoff + (a - vmaddr)
        return None
    def cstr(a):
        o = vm2off(a)
        if o is None:
            return None
        end = data.find(b"\0", o, o + 400)
        if end < 0:
            return None
        s = data[o:end]
        if len(s) and all(32 <= c < 127 or c in (9, 10) for c in s):
            return s.decode()
        return None
    hdr = sym(addr)
    if hdr:
        print(f"== {hdr[1]}\n   {demangled(hdr[1])[:300]}  (+{hdr[2]})")
    o = vm2off(addr)
    code = data[o:o+size]
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    adrp = {}
    last_adr = {}
    for ins in md.disasm(code, addr):
        note = ""
        m = ins.mnemonic
        if m in ("bl", "b") or m.startswith("b.") or m in ("cbz", "cbnz", "tbz", "tbnz"):
            try:
                tgt = ins.operands[-1].imm
                if ins.mnemonic in ("bl", "b") or True:
                    s = sym(tgt)
                    if s and (tgt == s[0] or tgt - s[0] < 0x2000):
                        if tgt == s[0]:
                            note = f"  -> {demangled(s[1])[:160]}"
                        else:
                            note = f"  -> {s[1][:60]}+{tgt-s[0]}"
            except Exception:
                pass
        elif m == "adrp":
            adrp[ins.operands[0].reg] = ins.operands[1].imm
        elif m == "add" and len(ins.operands) == 3 and ins.operands[1].type == capstone.arm64.ARM64_OP_REG and ins.operands[1].reg in adrp and ins.operands[2].type == capstone.arm64.ARM64_OP_IMM:
            a = adrp[ins.operands[1].reg] + ins.operands[2].imm
            s = cstr(a)
            if s:
                note = f'  ; "{s[:80]}"'
            else:
                note = f"  ; 0x{a:x}"
        elif m in ("fmov", "mov", "movk", "movz") and ins.operands and ins.operands[-1].type == capstone.arm64.ARM64_OP_IMM:
            v = ins.operands[-1].imm
            if m == "fmov" and v > 0x100000000:
                note = f"  ; double bits {struct.unpack('<d', struct.pack('<Q', v & 0xFFFFFFFFFFFFFFFF))[0]}"
            elif v > 0x1000000000000:
                note = f"  ; {struct.unpack('<d', struct.pack('<Q', v & 0xFFFFFFFFFFFFFFFF))[0]}"
        print(f"0x{ins.address:x}: {m:8s} {ins.op_str}{note}")

if __name__ == "__main__":
    main()
