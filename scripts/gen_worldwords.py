#!/usr/bin/env python3
"""gen_worldwords.py — regenerate Sources/TidyCore/WorldWords.swift from the binary.

Every array of the original WorldWords.o is an outlined Swift Array<String>
storage in __DATA_CONST,__const (32-byte header, 16-byte String slots -- see
scripts/const_array.py).  The one-time initializer of `signs`
(0x1005e9d54, 640 bytes) stores 9 (FileCategory, Words) tuples on the stack,
one per key tag 0...8; the three outlined-array pointers per tuple are the
Words fields in declaration order (settling, pointing, headings; an empty array
literal is __swiftEmptyArrayStorage).  formWords, numberedWork, letterOpenings
and letterClosings are `static let`s whose getters were dead-stripped (never
read), so only their outlined objects survive (0x10072df50, 0x10072ef50,
0x1007305b0, 0x100730810).

Usage: FF_REPO=<repo> python3 -I scripts/gen_worldwords.py [--check]
   --check  only compare with the file on disk (exit 1 on differences)
"""
import os, re, sys, struct
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn, capstone, const_array  # noqa: E402

SIGNS = [0x10074c390, 0x10074ca10, 0x10074cc30, 0x10074cd60, 0x10074d280, 0x10074d3f0, 0x10074d540,
         0x10074d9e0, 0x10074db00, 0x10074dd80, 0x10074de20, 0x10074e210, 0x10074e480,
         0x10074e510, 0x10074e820, 0x10074e960, 0x10074ee60, 0x10074f370, 0x10074f430,
         0x10074f530, 0x10074f9c0, 0x10074fd40]
DEAD = {"formWords": 0x10072df50, "numberedWork": 0x10072ef50,
        "letterOpenings": 0x1007305b0, "letterClosings": 0x100730810}
KEYS = ["invoice", "receipt", "bankStatement", "taxDocument", "contract",
        "idDocument", "ticket", "resume", "studyMaterial"]   # FileCategory tags 0...8
EMPTY = "__swiftEmptyArrayStorage"


def signs_elements():
    """Stack stores of the initializer -> per key (settling, pointing, headings) object addresses."""
    b = ff_fn.Bin()
    ZERO = (capstone.arm64.ARM64_REG_WZR, capstone.arm64.ARM64_REG_XZR)
    fn = 0x1005e9d54
    code = b.data[b.vm2off(fn):b.vm2off(fn) + 640]
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    pages, regs, mem = {}, {}, {}
    for ins in md.disasm(code, fn):
        ops = ins.operands
        m = ins.mnemonic
        if m == "adrp" and len(ops) == 2:
            pages[ops[0].reg] = ops[1].imm
            regs[ops[0].reg] = ops[1].imm
        elif m == "add" and len(ops) == 3 and ops[1].type == capstone.arm64.ARM64_OP_REG \
                and ops[2].type == capstone.arm64.ARM64_OP_IMM and pages.get(ops[1].reg) is not None:
            regs[ops[0].reg] = pages[ops[1].reg] + ops[2].imm
        elif m == "ldr" and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_MEM and pages.get(ops[1].mem.base) is not None:
            t = pages[ops[1].mem.base] + ops[1].mem.disp
            if t == 0x100756a28:
                regs[ops[0].reg] = EMPTY
        elif m in ("mov", "movz") and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_IMM:
            regs[ops[0].reg] = ops[1].imm
        elif m in ("strb", "str") and ops[1].type == capstone.arm64.ARM64_OP_MEM and ins.reg_name(ops[1].mem.base) == "sp":
            mem[ops[1].mem.disp] = (0 if ops[0].reg in ZERO else regs.get(ops[0].reg)), (m == "strb")
        elif m == "stp" and ops[2].type == capstone.arm64.ARM64_OP_MEM and ins.reg_name(ops[2].mem.base) == "sp":
            mem[ops[2].mem.disp] = regs.get(ops[0].reg), False
            mem[ops[2].mem.disp + 8] = regs.get(ops[1].reg), False
    out = []
    for i in range(9):
        key = mem[0x30 + 0x20 * i][0]
        assert key == i, (i, key)
        words = [mem[0x38 + 0x20 * i + 8 * j][0] for j in range(3)]
        out.append(words)
    return out


def lit(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def wrap(items, indent, per_line=7):
    """Lines of `per_line` literals; commas separate items (never a trailing comma)."""
    lines = []
    for i in range(0, len(items), per_line):
        chunk = items[i:i + per_line]
        last = i + per_line >= len(items)
        lines.append(indent + ", ".join(chunk) + ("" if last else ","))
    return lines


def arr(items, indent):
    if not items:
        return "[]"
    return "[\n" + "\n".join(wrap([lit(s) for s in items], indent + "    ")) + "\n" + indent + "]"


def render():
    b = ff_fn.Bin()
    els = signs_elements()
    L = []
    L.append("import Foundation")
    L.append("")
    L.append("// TidyCore/WorldWords.swift — the words that give a file away in fifteen scripts")
    L.append("// Reconstructed from the binary's outlined constant arrays (scripts/gen_worldwords.py).")
    L.append("")
    L.append("public enum WorldWords {")
    L.append("")
    L.append("    /// Words that point at one kind of document, in the languages a paper can be in.")
    L.append("    public struct Words {")
    L.append("        public var settling: [String]")
    L.append("        public var pointing: [String]")
    L.append("        public var headings: [String]")
    L.append("    }")
    L.append("")
    L.append("    /// For each kind of paper: the words that settle what it is, the words that")
    L.append("    /// point at it, and the headings it travels under.")
    L.append("    public static let signs: [FileCategory: Words] = [")
    body = []
    for idx, (key, words) in enumerate(zip(KEYS, els)):
        pieces = []
        for nm, w in zip(("settling", "pointing", "headings"), words):
            pieces.append((nm, "[]" if w == EMPTY else arr(const_array.decode_array(w), " " * 12).strip()))
        text = f"        .{key}: Words(\n"
        for j, (nm, a) in enumerate(pieces):
            text += f"            {nm}: {a}{',' if j < 2 else ''}\n"
        text += "        )" + ("," if idx < len(KEYS) - 1 else "")
        body.append(text)
    L.extend(body)
    L.append("    ]")
    for name, addr in DEAD.items():
        items = const_array.decode_array(addr)
        L.append("")
        L.append(f"    /// {name}: {len(items)} words.")
        L.append(f"    public static let {name}: [String] = " + arr(items, " " * 8))
    L.append("}")
    return "\n".join(L) + "\n"


def main():
    text = render()
    out = os.path.join(ff_fn.ROOT, "Sources/TidyCore/WorldWords.swift")
    if "--check" in sys.argv:
        cur = open(out, encoding="utf-8").read()
        if cur != text:
            sys.exit("WorldWords.swift differs from the binary-derived source")
        print("WorldWords.swift matches the binary")
        return
    open(out, "w", encoding="utf-8").write(text)
    print(f"wrote {out} ({text.count(chr(10))} lines)")


if __name__ == "__main__":
    main()
