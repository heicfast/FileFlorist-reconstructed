#!/usr/bin/env python3
"""gen_classifier_statics.py — regenerate the six static members of Sources/TidyCore/Classifier.swift
from the binary (the statics are data; the method bodies below them are left alone).

Usage: FF_REPO=<repo> python3 -I scripts/gen_classifier_statics.py [--check]

Evidence (one-time initializers in TidyCore/Classifier.o):
  formPhrases        0x10037b238  = WorldWords.formWords.map { plain($0).trimmingCharacters(in: .whitespaces) }
                                    (map codegen: _createNewBuffer(minimumCapacity: 35) over the formWords storage)
  englishSigns       0x10037af18  heap array of 9 Signs (category tag 0...8, 3 outlined arrays each)
  signs              0x10037a46c  englishSigns.map { guard let world = WorldWords.signs[$0.category] else { return $0 };
                                    per field: Set(base) then base + world.field.map{plain+trim}.filter{ seen.insert($0).inserted }
  plainHeadings      0x10037b0b8  Set literal from 0x10072e3c0 (20)
  codeExtensions     0x100379fd0  Set literal from 0x10072ea90 (34)
  numberedWorkPattern 0x10037b3ac  closure: " (" + [11 words] + WorldWords.numberedWork joined "|" + ") \\d+ "
"""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn, capstone, const_array  # noqa: E402

KEYS = ["invoice", "receipt", "bankStatement", "taxDocument", "contract",
        "idDocument", "ticket", "resume", "studyMaterial"]
EMPTY = "__swiftEmptyArrayStorage"


def lit(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def wrap(items, indent, per_line=7):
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


def english_signs():
    b = ff_fn.Bin()
    fn, size = 0x10037af18, 416
    code = b.data[b.vm2off(fn):b.vm2off(fn) + size]
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    pages, regs, mem = {}, {}, {}
    ZERO = (capstone.arm64.ARM64_REG_WZR, capstone.arm64.ARM64_REG_XZR)
    for ins in md.disasm(code, fn):
        ops = ins.operands
        m = ins.mnemonic
        if m == "adrp" and len(ops) == 2:
            pages[ops[0].reg] = ops[1].imm
        elif m == "add" and len(ops) == 3 and ops[1].type == capstone.arm64.ARM64_OP_REG and ops[2].type == capstone.arm64.ARM64_OP_IMM and pages.get(ops[1].reg) is not None:
            regs[ops[0].reg] = pages[ops[1].reg] + ops[2].imm
        elif m in ("mov", "movz") and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_IMM:
            regs[ops[0].reg] = ops[1].imm
        elif m == "ldr" and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_MEM and pages.get(ops[1].mem.base) is not None:
            t = pages[ops[1].mem.base] + ops[1].mem.disp
            regs[ops[0].reg] = EMPTY if t == 0x100756a28 else None
        elif m in ("strb", "str") and ops[1].type == capstone.arm64.ARM64_OP_MEM and ins.reg_name(ops[1].mem.base) == "x0":
            v = 0 if ops[0].reg in ZERO else regs.get(ops[0].reg)
            mem[ops[1].mem.disp] = v
        elif m == "stp" and ops[2].type == capstone.arm64.ARM64_OP_MEM and ins.reg_name(ops[2].mem.base) == "x0":
            d = ops[2].mem.disp
            mem[d] = 0 if ops[0].reg in ZERO else regs.get(ops[0].reg)
            mem[d + 8] = 0 if ops[1].reg in ZERO else regs.get(ops[1].reg)
    out = []
    for i in range(9):
        cat = mem[0x20 + 0x20 * i]
        assert cat == i, (i, cat)
        words = []
        for j in range(3):
            v = mem[0x28 + 0x20 * i + 8 * j]
            words.append([] if v == EMPTY else const_array.decode_array(v))
        out.append(words)
    return out


def render():
    L = []
    L.append("    /// How surely a file's words name its kind.")
    L.append("    public enum Certainty: String, RawRepresentable, Sendable {")
    L.append("        case weak")
    L.append("        case likely")
    L.append("        case certain")
    L.append("    }")
    L.append("")
    L.append("    /// The signs one category leaves in a document's words.")
    L.append("    public struct Signs {")
    L.append("        let category: FileCategory")
    L.append("        let settling: [String]")
    L.append("        let pointing: [String]")
    L.append("        var headings: [String]")
    L.append("    }")
    L.append("")
    L.append("    /// The signs each category leaves, in English.")
    L.append("    static let englishSigns: [Signs] = [")
    for key, (settling, pointing, headings) in zip(KEYS, english_signs()):
        L.append(f"        Signs(category: .{key},")
        for j, (nm, items) in enumerate((("settling", settling), ("pointing", pointing), ("headings", headings))):
            a = arr(items, " " * 12)
            L[-1] = L[-1]  # no-op
            L.append(f"            {nm}: {a}{',' if j < 2 else ''}")
        L.append("        )" + ("," if key != KEYS[-1] else ""))
    L.append("    ]")
    L.append("")
    L.append("    /// All the signs, every language that came with the build: the English signs,")
    L.append("    /// then the world's words made plain, each once.")
    L.append("    static let signs: [Signs] = englishSigns.map { sign in")
    L.append("        guard let world = WorldWords.signs[sign.category] else { return sign }")
    L.append("        var seen = Set(sign.settling)")
    L.append("        let settling = sign.settling + world.settling.map { plain($0).trimmingCharacters(in: .whitespaces) }.filter { seen.insert($0).inserted }")
    L.append("        seen = Set(sign.pointing)")
    L.append("        let pointing = sign.pointing + world.pointing.map { plain($0).trimmingCharacters(in: .whitespaces) }.filter { seen.insert($0).inserted }")
    L.append("        seen = Set(sign.headings)")
    L.append("        let headings = sign.headings + world.headings.map { plain($0).trimmingCharacters(in: .whitespaces) }.filter { seen.insert($0).inserted }")
    L.append("        return Signs(category: sign.category, settling: settling, pointing: pointing, headings: headings)")
    L.append("    }")
    L.append("")
    L.append("    /// Headings that mean a document is a menu, a manual or a quotation — not a form of any kind.")
    L.append("    static let plainHeadings: Set<String> = " + arr(const_array.decode_array(0x10072e3c0), " " * 8))
    L.append("")
    L.append("    /// Extensions that make a file source code.")
    L.append("    static let codeExtensions: Set<String> = " + arr(const_array.decode_array(0x10072ea90), " " * 8))
    L.append("")
    L.append("    /// The shape of a working name a machine gave a file: \"(untitled 3)\", \"(lecture 12)\".")
    L.append("    static let numberedWorkPattern: String = { () -> String in")
    L.append("        var words = " + arr(const_array.decode_array(0x10072ee80), " " * 8).replace("\n", "\n        ") + "")
    L.append("        words += WorldWords.numberedWork")
    L.append("        var pattern = \" (\"")
    L.append("        pattern += words.joined(separator: \"|\")")
    L.append("        pattern += \") \\\\d+ \"")
    L.append("        return pattern")
    L.append("    }()")
    L.append("")
    L.append("    /// Words that say a document is a form, in any language the words come in.")
    L.append("    static let formPhrases: [String] = WorldWords.formWords.map { plain($0).trimmingCharacters(in: .whitespaces) }")
    return "\n".join(L) + "\n"


def main():
    text = render()
    path = os.path.join(ff_fn.ROOT, "Sources/TidyCore/Classifier.swift")
    src = open(path, encoding="utf-8").read()
    end = src.index("    /// Read a file's words and name its kind, with how surely.")
    start = src.rindex("\n\n    /// Words that say a document is a form, in any language the words come in.", 0, end)
    start += 2 if start >= 0 else 0
    start = src.rindex("    /// Words that say a document is a form", 0, end)
    # the statics region begins at the first static (the old formPhrases block) and runs to the first method
    first = src.index("public enum Classifier {")
    start = src.index("\n    /// ", first) + 1
    new = src[:start] + text + src[end:]
    if "--check" in sys.argv:
        if new != src:
            sys.exit("Classifier.swift statics differ from the binary-derived source")
        print("Classifier.swift statics match the binary")
        return
    open(path, "w", encoding="utf-8").write(new)
    print("rewrote Classifier.swift statics")


if __name__ == "__main__":
    main()
