#!/usr/bin/env python3
"""ff_guides.py — decode every @Generable `generationSchema` getter of the original
binary into the ordered property list the source spelled as
    @Guide(description: "…", <constraints>) var name: Type
Usage: FF_REPO=<repo> python3 -I ff_guides.py [NAME_REGEX]
  NAME_REGEX  restricts to getters whose demangled name matches (default: all)

Evidence: each `FoundationModels.GenerationSchema.Property.init(name:description:type:guides:)`
call in the getter carries
  x0/x1  name            — Swift small string (mov/movk immediates + the count word)
  x2/x3  description      — count word + cstring pointer (0x8000…0000 tag) or x3 = 0 (nil)
  x4     property type    — metadata symbol (…SS = String, …Si = Int, …Sb = Bool …)
  x5     guides           — __swiftEmptyArrayStorage = []; otherwise the array built
                             since the previous Property.init (calls to
                             GenerationGuide.count/range/anyOf… with their arguments)
  x7     the owner's Generable witness table (names the struct)
"""
import os, re, sys
import capstone

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402

ARM = capstone.arm64
X = {ARM.ARM64_REG_X0 + i: f"x{i}" for i in range(29)}
W = {ARM.ARM64_REG_W0 + i: f"x{i}" for i in range(29)}
XZ = {ARM.ARM64_REG_XZR: "xz", ARM.ARM64_REG_WZR: "xz"}
ALL = {**X, **W, **XZ}
KNOWN_META = {"_$sSS": "String", "_$sSi": "Int", "_$sSb": "Bool", "_$sSd": "Double",
              "_$s10Foundation4DateV": "Date"}
CALLEE_SAVED = {f"x{i}" for i in range(19, 29)}


def smallstr(lo, hi):
    """Swift small string from the two words (x = bytes, y = count word)."""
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


def imm(v):
    return v[1] if v and v[0] == "imm" else None


def decode_getter(b, addr, size):
    o = b.vm2off(addr)
    code = b.data[o:o + size]
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    reg = {}          # "x0" -> ("imm", value) | ("sym", name) | ("addr", page)
    props, window = [], []
    owner = None
    last_cs = None
    last_witness = None
    PROP = "GenerationSchemaV8PropertyV4name11description4type6guides"
    for ins in md.disasm(code, addr):
        m, ops = ins.mnemonic, ins.operands
        rn = lambda op: ALL.get(op.reg)  # noqa: E731
        if m == "adrp" and len(ops) == 2:
            reg[rn(ops[0])] = ("imm", ops[1].imm)
        elif m in ("add", "sub") and len(ops) == 3 and ops[1].type == ARM.ARM64_OP_REG and ops[2].type == ARM.ARM64_OP_IMM:
            v = imm(reg.get(rn(ops[1])))
            if v is not None:
                t = v + ops[2].imm if m == "add" else v - ops[2].imm
                reg[rn(ops[0])] = ("imm", t & 0xFFFFFFFFFFFFFFFF)
        elif m == "orr" and len(ops) == 3 and ops[1].type == ARM.ARM64_OP_REG and ops[2].type == ARM.ARM64_OP_IMM:
            v = imm(reg.get(rn(ops[1])))
            if v is not None:
                reg[rn(ops[0])] = ("imm", v | ops[2].imm)
        elif m == "ldr" and len(ops) == 2 and ops[1].type == ARM.ARM64_OP_MEM:
            base = ALL.get(ops[1].mem.base)
            v = imm(reg.get(base))
            if v is not None:
                t = v + ops[1].mem.disp
                p = b.pointer(t)
                ex = b.exact_sym(t)
                name = None
                if isinstance(p, str) and p.startswith("0x"):
                    sy = b.sym(int(p.split()[0], 16))
                    name = b.cache.get(sy[1], sy[1]) if sy else None
                elif isinstance(p, str):
                    name = p
                elif ex:
                    name = b.cache.get(ex, ex)
                reg[rn(ops[0])] = ("sym", name) if name else ("imm", t)
        elif m in ("mov", "movz") and len(ops) == 2:
            if ops[1].type == ARM.ARM64_OP_IMM:
                reg[rn(ops[0])] = ("imm", ops[1].imm & 0xFFFFFFFFFFFFFFFF)
            elif ops[1].type == ARM.ARM64_OP_REG:
                src = reg.get(rn(ops[1]))
                if src is not None:
                    reg[rn(ops[0])] = src
                else:
                    reg.pop(rn(ops[0]), None)
        elif m == "movk" and ops[0].type == ARM.ARM64_OP_REG and ops[1].type == ARM.ARM64_OP_IMM:
            r = rn(ops[0])
            v = imm(reg.get(r))
            if v is None:
                continue
            sh = ops[2].imm if len(ops) == 3 else (ops[1].shift.value if ops[1].shift.type != 0 else 0)
            reg[r] = ("imm", (v & ~(0xFFFF << sh)) | ((ops[1].imm & 0xFFFF) << sh))
        elif m in ("bl", "b") and ops and ops[0].type == ARM.ARM64_OP_IMM:
            t = ops[0].imm
            s = b.stub_names.get(t)
            if not s:
                sy = b.sym(t)
                s = b.cache.get(sy[1], sy[1]) if sy else None
            if s and "lazy protocol witness table accessor for type" in s:
                mm = re.search(r"accessor for type (\S+) and conformance (\S+) : FoundationModels.Generable", s)
                if mm:
                    last_witness = mm.group(1)
                    if owner is None:
                        owner = mm.group(1)
            if s and PROP in s:
                nm = smallstr(imm(reg.get("x0")), imm(reg.get("x1")))
                x3 = imm(reg.get("x3"))
                # the literal's _StringStorage object sits 0x20 before its bytes (tag 0x8000…)
                desc = b.cstr((x3 & 0x7FFFFFFFFFFFFFFF) + 0x20, 4000) if (x3 and x3 >> 63) else None
                x4 = reg.get("x4")
                typ = KNOWN_META.get(x4[1], x4[1]) if x4 and x4[0] == "sym" else last_witness
                x5 = reg.get("x5")
                empty = bool(x5 and x5[0] == "sym" and "EmptyArray" in x5[1])
                g = "[]" if empty else "[ " + "; ".join(re.sub(r"\[stub\]", "", w)[:100] for w in window) + " ]"
                props.append((nm, desc, typ, g, list(window)))
                window = []
            elif s and ("GenerationGuide" in s):
                window.append(f"{s}({imm(reg.get('x0'))},{imm(reg.get('x1'))},{imm(reg.get('x2'))})")
            if m == "bl":
                for r in list(reg):
                    if r not in CALLEE_SAVED:
                        reg.pop(r, None)
    return owner, props


def fmt_skeleton(owner, props):
    lines = [f"struct {owner.split('.')[-1]} {{"]
    for nm, desc, typ, g, w in props:
        d = f'description: "{desc}"' if desc is not None else "description: nil"
        extra = "" if g == "[]" else f"  // guides: {g}"
        lines.append(f"    @Guide({d}) var {nm}: {typ}{extra}")
    lines.append("}")
    return "\n".join(lines)


def main():
    b = ff_fn.Bin()
    b.cache = ff_fn.load_cache()
    groups = ff_fn.debug_map(b)
    pat = sys.argv[1] if len(sys.argv) > 1 else "generationSchema.getter"
    out, seen = [], set()
    for (module, base), fns in groups.items():
        if module not in ("TidyCore", "Tidy"):
            continue
        for fn in fns:
            addr, size, name = fn["addr"], fn["size"], fn["name"]
            if not addr or addr in seen:
                continue
            dem = b.cache.get(name, name)
            if "generationSchema.getter" not in dem or not re.search(pat, dem):
                continue
            if "lazy" in dem or "specialization" in dem:
                continue
            seen.add(addr)
            owner, props = decode_getter(b, addr, size)
            out.append((owner or base, addr, size, props))
    for owner, addr, size, props in out:
        if not props:
            continue
        print(f"\n== {owner}  0x{addr:x} size {size}")
        for nm, desc, typ, g, w in props:
            print(f"   {str(nm):22s} {str(typ):26s} guides={g}")
            print(f"        {desc!r}")


if __name__ == "__main__":
    main()
