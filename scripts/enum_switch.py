#!/usr/bin/env python3
"""enum_switch.py — decode a Swift `switch self` getter that returns inline small
strings through a jump table (enum raw-value / label / plural / icon getters).

Usage: FF_REPO=<repo> python3 -I scripts/enum_switch.py 0xFNADDR [size] [--table]

The compiler emits:
    <prologue: default case loads x0/x1>        ; the fall-through case
    and  x8, x8, #0xff                            ; case tag
    adrp/add x9, #<table addr>                   ; byte table: tag -> (body - base)/4
    adr  x10, #BASE ; ldrb w11,[x9,x8] ; add x10,x10,x11,lsl#2 ; br x10
    <case bodies: mov/movk/movn into x0/x1 (and w registers) then ret>
Registers keep their prologue value unless a body rewrites them, so a body that
only sets x0 shares the prologue's x1 (count byte).  Prints tag -> string.
`--table` prints the raw jump table too.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn, capstone  # noqa: E402

b = ff_fn.Bin()
b.cache = ff_fn.load_cache()
M = (1 << 64) - 1
X0 = capstone.arm64.ARM64_REG_X0


def decode(fn, size=None):
    if size is None:
        groups = ff_fn.debug_map(b)
        for (_m, _f), fns in groups.items():
            for f in fns:
                if f["addr"] == fn and f["size"]:
                    size = f["size"]
    code = b.data[b.vm2off(fn):b.vm2off(fn) + (size or 600)]
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    ins = {i.address: i for i in md.disasm(code, fn)}

    def X(r):
        n = md.reg_name(r)
        return X0 + int(n[1:]) if n[0] == "w" else r

    def step(regs, i):
        ops = i.operands
        m = i.mnemonic
        if m in ("mov", "movz") and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_IMM:
            regs[X(ops[0].reg)] = ops[1].imm & M
        elif m == "movn" and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_IMM:
            regs[X(ops[0].reg)] = (~ops[1].imm) & M
        elif m == "movk" and ops[0].type == capstone.arm64.ARM64_OP_REG:
            sh = ops[1].shift.value if ops[1].shift.type else (ops[2].imm if len(ops) > 2 else 0)
            r = X(ops[0].reg)
            regs[r] = (regs.get(r, 0) & ~(0xFFFF << sh)) | ((ops[1].imm & 0xFFFF) << sh)
        elif m == "orr" and len(ops) == 3 and ops[2].type == capstone.arm64.ARM64_OP_IMM:
            regs[X(ops[0].reg)] = regs.get(X(ops[1].reg), 0) | (ops[2].imm & M)
        elif m == "adrp" and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_IMM:
            regs[X(ops[0].reg)] = ops[1].imm
        elif m == "add" and len(ops) == 3 and ops[2].type == capstone.arm64.ARM64_OP_IMM and ops[1].type == capstone.arm64.ARM64_OP_REG:
            if ops[2].imm == 0x20:          # native bias: large string bytes at +32
                regs[X(ops[0].reg)] = regs.get(X(ops[1].reg), 0) + 0x20
            else:
                regs[X(ops[0].reg)] = regs.get(X(ops[1].reg), 0) + (ops[2].imm & M)
        elif m == "sub" and len(ops) == 3 and ops[2].type == capstone.arm64.ARM64_OP_IMM and ops[1].type == capstone.arm64.ARM64_OP_REG:
            regs[X(ops[0].reg)] = (regs.get(X(ops[1].reg), 0) - ops[2].imm) & M
        elif m == "orr" and len(ops) == 3 and ops[2].type == capstone.arm64.ARM64_OP_REG and ops[1].type == capstone.arm64.ARM64_OP_IMM:
            regs[X(ops[0].reg)] = (ops[1].imm & M) | regs.get(X(ops[2].reg), 0)
        return regs

    def text(regs):
        x0 = regs.get(X0, 0)
        x1 = regs.get(X0 + 1, 0)
        raw = x0.to_bytes(8, "little") + (x1 & ((1 << 56) - 1)).to_bytes(7, "little")
        disc = x1 >> 56
        if 0xA0 <= disc <= 0xEF:
            n = disc & 0xF
            return "small", raw[:n].decode("utf8", "replace")
        # large: w1 is an unslid pointer (low 36 bits); bytes at +32, count in x0 low bits
        if x1 >> 36:
            addr = x1 & 0xFFFFFFFFF
            if addr < 0x100000000:
                addr += 0x100000000          # unslid relative form; absolute otherwise
            o = b.vm2off(addr + 0x20)
            if o is not None:
                return "large", b.data[o:o + (x0 & 0xFFFFFFFFFFFF)].decode("utf8", "replace")
        return None, (hex(x0), hex(x1))

    # prologue: everything before the br -- track adrp+add targets per register;
    # the table is the target of the register the `ldrb [xN, x8]` reads through
    a = fn
    regs = {}
    pages = {}
    targets = {}
    base = tbl = None
    while a in ins:
        i = ins[a]
        m, ops = i.mnemonic, i.operands
        if m == "adrp" and len(ops) == 2:
            pages[ops[0].reg] = ops[1].imm
        elif m == "add" and len(ops) == 3 and ops[2].type == capstone.arm64.ARM64_OP_IMM and pages.get(ops[1].reg) is not None:
            t = pages[ops[1].reg] + ops[2].imm
            targets[ops[0].reg] = t
            pages[ops[0].reg] = None
        elif m == "adr" and len(ops) == 2 and md.reg_name(ops[0].reg) == "x10":
            base = ops[1].imm
        elif m == "ldrb" and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_MEM:
            tbl = targets.get(ops[1].mem.base)
        if m == "br":
            break
        regs = step(regs, i)
        a += 4
    if base is None or tbl is None:
        return None, None, None
    pro = dict(regs)
    out = []
    for k in range(64):
        o = b.vm2off(tbl + k)
        if o is None:
            break
        ent = b.data[o]
        body = base + ent * 4
        if body not in ins and body != fn + 0x78:
            pass
        regs = dict(pro)
        a = body
        guard = 0
        while a in ins and guard < 80:
            i = ins[a]
            m, ops = i.mnemonic, i.operands
            if m == "ret":
                break
            if m == "b" and ops and ops[0].type == capstone.arm64.ARM64_OP_IMM and ops[0].imm in ins:
                a = ops[0].imm          # case bodies jump into a shared tail; follow it
                guard += 1
                continue
            if m in ("cbz", "cbnz", "tbz", "tbnz"):
                break                   # a data-dependent tail: stop at the test
            regs = step(regs, i)
            a += 4
            guard += 1
        kind, val = text(regs)
        out.append((k, hex(body), kind, val))
        # stop when the table entry repeats the first (padding) excessively
        if "--table" not in sys.argv and k > 23 and k > len(out) and ent == 0 and kind is None:
            break
    return out, base, tbl


def main():
    argv = [a for a in sys.argv[1:] if not a.startswith("--")]
    fn = int(argv[0], 16)
    size = int(argv[1], 0) if len(argv) > 1 else None
    out, base, tbl = decode(fn, size)
    if out is None:
        sys.exit("jump table not found")
    print(f"base {base:#x} table {tbl:#x}")
    seen = set()
    for k, body, kind, val in out:
        if body == hex(base) and k > 0 and kind is None:
            break
        print(f"{k:3d}  {body}  {kind or '??':5s}  {val!r}")


if __name__ == "__main__":
    main()
