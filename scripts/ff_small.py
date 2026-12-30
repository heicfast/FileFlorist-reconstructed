#!/usr/bin/env python3
"""ff_small.py — the Swift small strings a function builds from mov/movk
immediates (names, SF symbol names, tab titles, keys), in address order, with
the register and the count word when one follows.  Complements ff_fn.py's
`--strings`, which reads cstrings and `stp`-joined pairs only.

Usage: FF_REPO=<repo> python3 -I ff_small.py @0xADDR [size]     (debug-map bounds)
                                               NAME_REGEX --max N
"""
import os, re, sys
import capstone

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402

ARM = capstone.arm64
X = {ARM.ARM64_REG_X0 + i: f"x{i}" for i in range(29)}
W = {ARM.ARM64_REG_W0 + i: f"x{i}" for i in range(29)}
ALL = {**X, **W, ARM.ARM64_REG_XZR: "xz", ARM.ARM64_REG_WZR: "xz"}


def smallstr(lo, hi):
    if lo is None or hi is None:
        return None
    disc = (hi >> 56) & 0xFF
    if 0xE1 <= disc <= 0xEF:
        n = disc - 0xE0
        raw = (lo & 0xFFFFFFFFFFFFFFFF).to_bytes(8, "little") + (hi & ((1 << 56) - 1)).to_bytes(7, "little")
        try:
            return raw[:n].decode("utf8")
        except UnicodeDecodeError:
            return None
    return None


def scan(b, addr, size):
    o = b.vm2off(addr)
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    val, start = {}, {}
    out = []
    for ins in md.disasm(b.data[o:o + size], addr):
        m, ops = ins.mnemonic, ins.operands
        if m in ("mov", "movz") and len(ops) == 2 and ops[0].type == ARM.ARM64_OP_REG and ops[1].type == ARM.ARM64_OP_IMM:
            r = ALL[ops[0].reg]
            val[r] = ops[1].imm & 0xFFFFFFFFFFFFFFFF
            start[r] = ins.address
        elif m == "movk" and ops[0].type == ARM.ARM64_OP_REG and ops[1].type == ARM.ARM64_OP_IMM and ALL[ops[0].reg] in val:
            r = ALL[ops[0].reg]
            sh = ops[2].imm if len(ops) == 3 else (ops[1].shift.value if ops[1].shift.type != 0 else 0)
            val[r] = (val[r] & ~(0xFFFF << sh)) | ((ops[1].imm & 0xFFFF) << sh)
        elif m == "orr" and len(ops) == 3 and ops[1].type == ARM.ARM64_OP_REG and ops[2].type == ARM.ARM64_OP_IMM and ALL[ops[1].reg] in val:
            r = ALL[ops[0].reg]
            val[r] = val[ALL[ops[1].reg]] | ops[2].imm
        elif m == "mov" and len(ops) == 2 and ops[0].type == ARM.ARM64_OP_REG and ops[1].type == ARM.ARM64_OP_REG and ALL.get(ops[1].reg) in val and ALL.get(ops[0].reg):
            val[ALL[ops[0].reg]] = val[ALL[ops[1].reg]]
        elif m in ("bl", "blr"):
            for i in range(0, 19):
                val.pop(f"x{i}", None)
            continue
        # report strings: any two live registers forming a small string (lo, hi)
        for r in list(val):
            if r not in val:      # consumed as a partner word by an earlier pair
                continue
            v = val[r]
            if v >> 56 == 0xE0 or (0xE1 <= (v >> 56) <= 0xEF):
                # count word in r: find a partner register with a lo word
                for r2 in list(val):
                    if r2 != r and val[r2] < 0x100000000000000 and (val[r2] >> 56) != 0xE0:
                        s = smallstr(val[r2], v)
                        if s and s.isprintable():
                            out.append((start.get(r2, ins.address), r2, s))
                            val.pop(r, None); val.pop(r2, None)
                            break
    for a, r, s in out:
        print(f"0x{a:x}  {r:3s}  {s!r}")
    return out


def main():
    b = ff_fn.Bin()
    b.cache = ff_fn.load_cache()
    argv = sys.argv[1:]
    if argv and argv[0].startswith("@0x"):
        addr = int(argv[0][1:], 16)
        groups = ff_fn.debug_map(b)
        size = int(argv[1]) if len(argv) > 1 and argv[1].isdigit() else None
        if size is None:
            for (mod, base), fns in groups.items():
                for fn in fns:
                    if fn["addr"] == addr:
                        size = fn["size"]
        scan(b, addr, size)
    else:
        pat = argv[0]
        mx = int(argv[argv.index("--max") + 1]) if "--max" in argv else 60
        groups = ff_fn.debug_map(b)
        seen = set()
        n = 0
        for (mod, base), fns in groups.items():
            for fn in fns:
                a = fn["addr"]
                if not a or a in seen or not fn["size"]:
                    continue
                seen.add(a)
                dem = b.cache.get(fn["name"], fn["name"])
                if not re.search(pat, dem) or "resume" in dem:
                    continue
                res = scan(b, a, fn["size"])
                if res:
                    print(f"\n== {mod}/{base} 0x{a:x}  {re.sub(chr(10), ' ', dem)[:150]}")
                    n += 1
                    if n >= mx:
                        return


if __name__ == "__main__":
    main()
