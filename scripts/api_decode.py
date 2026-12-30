#!/usr/bin/env python3
"""api_decode.py — annotated disassembly of the original's function(s) named by a
demangled-substring: `bl`/`b` targets resolved through the stub table and the
nlist, adrp/add loads in __cstring/__const spelled out, GOT slots resolved, and
immediates (mov/movk/movn/orr/fmov) printed so small strings and constants read.

Usage: FF_REPO=<repo> python3 -I scripts/api_decode.py <substring> [max_bytes]
   FF_SWIFT_DEMANGLE=<path> is honoured for names the cache does not know.
The substring is matched against the debug map's function names (FUN stabs with
a size); every match is dumped, largest first.
"""
import os, re, sys, struct, capstone
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402

b = ff_fn.Bin()
b.cache = ff_fn.load_cache()
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
md.detail = True
A = capstone.arm64
stub = b.stub_names
MAX = int(sys.argv[2], 0) if len(sys.argv) > 2 else 4000


def name_at(t):
    n = stub.get(t)
    if n:
        return n + " [stub]"
    s = b.sym(t)
    return b.cache.get(s[1], s[1]) if s else None


def annotate(ins, pages):
    ops = ins.operands
    m = ins.mnemonic
    line = f"{ins.address:#x} {m} {ins.op_str}"
    if m in ("bl", "b") and ops and ops[0].type == A.ARM64_OP_IMM:
        line += "   ; " + str(name_at(ops[0].imm))[:120]
    elif m == "adrp":
        pages[ins.reg_name(ops[0].reg)] = ops[1].imm
    elif m == "add" and len(ops) == 3 and ops[2].type == A.ARM64_OP_IMM and pages.get(ins.reg_name(ops[1].reg)) is not None:
        t = pages[ins.reg_name(ops[1].reg)] + ops[2].imm
        off = b.vm2off(t)
        extra = ""
        if off:
            raw = b.data[off:off + 64]
            if raw and 32 <= raw[0] < 127:
                extra = " " + repr(raw.split(b"\0")[0][:60].decode("utf-8", "replace"))
        line += f"   ; {t:#x}{extra}"
    elif m == "ldr" and len(ops) == 2 and ops[1].type == A.ARM64_OP_MEM and pages.get(ins.reg_name(ops[1].mem.base)) is not None:
        t = pages[ins.reg_name(ops[1].mem.base)] + ops[1].mem.disp
        off = b.vm2off(t)
        if off:
            w = struct.unpack_from("<Q", b.data, off)[0]
            tgt = 0x100000000 + (w & 0xFFFFFFFFF)
            sy = b.sym(tgt)
            line += f"   ; [{t:#x}] -> {name_at(tgt) if sy else hex(tgt)}"
        else:
            line += f"   ; [{t:#x}]"
    elif m in ("mov", "movz", "movk", "movn", "orr", "fmov", "cmp", "cset", "csel", "ubfx", "sbfx", "ubfiz", "sbfiz",
              "ldr", "ldur", "str", "stur", "ldrb", "ldrsw", "ldrh", "strh", "sxtw", "uxt", "bfi", "bfxil"):
        parts = []
        for o in ops:
            if o.type == A.ARM64_OP_IMM:
                v = o.imm
                sh = o.shift.value if o.shift.type else 0
                if m in ("movz", "movk", "movn", "orr") and 32 <= (v & 0xFFFF) < 127 and (v >> 16) < 127:
                    parts.append(f"{v:#x}{'<<' + str(sh) if sh else ''}=" + repr(chr(v & 0xFFFF) + (chr(v >> 16) if v >> 16 else "")))
                else:
                    parts.append(f"{v:#x}{'<<' + str(sh) if sh else ''}")
            else:
                parts.append(ins.reg_name(o.reg) if o.type == A.ARM64_OP_REG else ins.op_str)
        line += "   ; " + " ".join(parts)
    return line[:210]


def main():
    want = sys.argv[1]
    g = ff_fn.debug_map(b)
    hits = []
    for (mod, f), fns in g.items():
        for x in fns:
            if x.get("stab") == "FUN" and x["size"] and want in x["name"]:
                hits.append((x["size"], x["addr"], x["size"], f"{mod}/{f}", x["name"]))
    if not hits:
        sys.exit(f"no function whose name contains {want!r}")
    for _s, addr, size, f, name in sorted(hits, reverse=True):
        size = min(size, MAX)
        print(f"== {name[:160]}  ({size} bytes, {f})")
        off = b.vm2off(addr)
        pages = {}
        for ins in md.disasm(b.data[off:off + size], addr):
            print(annotate(ins, pages))


if __name__ == "__main__":
    main()
