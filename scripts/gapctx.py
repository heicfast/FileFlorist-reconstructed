#!/usr/bin/env python3
"""gapctx.py — for each original string missing from the sources (cstr_gap's
list), print a compact context window around the referencing instruction:
the calls, string loads and immediates within N instructions before/after.
Usage: FF_REPO=<repo> python3 -I scripts/gapctx.py UNIT_SUBSTR [--wide N] [--all]
"""
import os, re, sys, bisect, collections
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402
import capstone  # noqa: E402

ROOT = os.environ["FF_REPO"]
args = sys.argv[1:]
unit_filter = args[0] if args and not args[0].startswith("--") else None
WIDE = int(args[args.index("--wide") + 1]) if "--wide" in args else 14
SHOW_ALL = "--all" in args

b = ff_fn.Bin(os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"))
b.cache = ff_fn.load_cache()
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
md.detail = True
A = capstone.arm64

# --- the strings of the original (16+ bytes, printable)
cs = {}
for segname, sectname, addr, size, offset, flags, r1, r2 in b.sects:
    if sectname in ("__cstring", "__oslogstring"):
        o, end = offset, offset + size
        while o < end:
            e = b.data.find(b"\0", o, end)
            if e < 0:
                break
            s = b.data[o:e]
            if len(s) >= 16:
                try:
                    t = s.decode("utf8")
                    if t.isprintable() or "\n" in t or "\t" in t:
                        cs[addr + (o - offset)] = t
                except UnicodeDecodeError:
                    pass
            o = e + 1
cs_addrs = sorted(cs)

# --- our sources' literals (same rough rule as cstr_gap)
src_text = ""
for mod in sorted(os.listdir(os.path.join(ROOT, "Sources"))):
    d = os.path.join(ROOT, "Sources", mod)
    for fn in sorted(os.listdir(d)):
        if fn.endswith(".swift"):
            src_text += open(os.path.join(d, fn), encoding="utf8").read() + "\n"
raw = "\x00".join(sorted(set(m.group(1) for m in re.finditer(r'#{0,2}"((?:[^"\\\n]|\\.)*)"', src_text))))
def unesc(s):
    try:
        return s.encode("utf-8").decode("unicode_escape").encode("latin1").decode("utf-8")
    except Exception:
        return s
raw_u = "\x00".join(sorted(set(unesc(m.group(1)) for m in re.finditer(r'(?<!#)"((?:[^"\\\n]|\\.)*)"', src_text))))
def present(s):
    # the string itself, or any 12+ byte literal segment of it (interpolations split literals)
    if s in raw or s in raw_u:
        return True
    return any(len(seg.strip()) >= 12 and seg.strip() in raw for seg in re.split(r"\\n|\n", s))

groups = ff_fn.debug_map(b)

def short(name):
    name = re.sub(r"function signature specialization <(.*?)> of ", r"[\1] ", name)
    name = re.sub(r"generic specialization <(.*?)> of ", r"<\1> ", name)
    name = re.sub(r"merged ", "", name)
    return name[:150]

def name_at(t):
    n = b.stub_names.get(t)
    if n:
        return n + " [stub]"
    s = b.sym(t)
    if s is None:
        return f"0x{t:x}"
    if isinstance(s, tuple):
        return f"{s[1]}+{s[2]:#x}"
    return s

for (mod, base), fns in sorted(groups.items(), key=lambda kv: str(kv[0])):
    if mod is None:
        continue
    unit = f"{mod}/{base}"
    if unit_filter and unit_filter not in unit:
        continue
    hits = collections.defaultdict(list)   # fn addr -> [(ins index, cs addr)]
    fn_ins = {}
    for fn in fns:
        addr, size = fn["addr"], fn["size"]
        if not addr or not size or size > 200000:
            continue
        o = b.vm2off(addr)
        if o is None:
            continue
        ins = list(md.disasm(b.data[o:o + size], addr))
        pages = {}
        found = []
        for i, x in enumerate(ins):
            ops = x.operands
            if x.mnemonic == "adrp" and len(ops) == 2:
                pages[ops[0].reg] = ops[1].imm
            elif x.mnemonic == "add" and len(ops) == 3 and ops[1].type == A.ARM64_OP_REG and ops[2].type == A.ARM64_OP_IMM and ops[1].reg in pages:
                t = pages[ops[1].reg] + ops[2].imm
                j = bisect.bisect_left(cs_addrs, t)
                if j < len(cs_addrs) and cs_addrs[j] == t:
                    s = cs[t]
                    if not present(s):
                        found.append((i, t))
        if found:
            fn_ins[addr] = ins
            hits[addr] = found
    if not hits:
        continue
    print(f"\n######## {unit}")
    for fa, found in sorted(hits.items()):
        ins = fn_ins[fa]
        nm = next(f["name"] for f in fns if f["addr"] == fa)
        print(f"\n=== fn 0x{fa:x} ({len(ins)} ins) {short(nm)}")
        shown = set()
        for i, t in found:
            print(f"  --- string 0x{t:x}: {cs[t][:160]!r}")
            lo, hi = max(0, i - WIDE), min(len(ins), i + WIDE + 1)
            for k in range(lo, hi):
                if k in shown:
                    continue
                x = ins[k]
                ops = x.operands
                line = f"    {x.address:#x}: {x.mnemonic:8s}"
                ann = ""
                if x.mnemonic in ("bl", "b") and ops and ops[0].type == A.ARM64_OP_IMM:
                    ann = "-> " + short(name_at(ops[0].imm))
                elif x.mnemonic == "adrp" and len(ops) == 2:
                    pages = {ops[0].reg: ops[1].imm}
                    line += f" {x.op_str}"
                    print(line)
                    shown.add(k)
                    continue
                elif x.mnemonic == "add" and len(ops) == 3 and ops[2].type == A.ARM64_OP_IMM:
                    # try resolve a string
                    reg = ops[1].reg
                    for j in range(k - 1, max(0, k - 40), -1):
                        y = ins[j]
                        if y.mnemonic == "adrp" and y.operands[0].reg == reg:
                            t2 = y.operands[1].imm + ops[2].imm
                            if t2 in cs:
                                ann = f";; {cs[t2][:90]!r}"
                            else:
                                n2 = b.stub_names.get(t2) or b.sym(t2)
                                if isinstance(n2, tuple):
                                    n2 = f"{n2[1]}+{n2[2]:#x}"
                                if n2:
                                    ann = f";; {short(n2)}"
                            break
                elif x.mnemonic in ("mov", "movk", "movz") and len(ops) == 2 and ops[1].type == A.ARM64_OP_IMM:
                    v = ops[1].imm
                    if 0x20 <= v < 0x7f000000 and v & 0xff:
                        bs = v.to_bytes(8, "little").rstrip(b"\0")
                        if all(0x20 <= c < 0x7f for c in bs):
                            ann = f";; small str {bs!r}"
                if x.mnemonic.startswith("b") or x.mnemonic.startswith("cb") or x.mnemonic.startswith("tb") or x.mnemonic in ("ret",):
                    if x.mnemonic == "bl":
                        pass
                line += f" {x.op_str}"
                if x.mnemonic in ("bl", "blr", "cbz", "cbnz", "tbz", "tbnz", "cmp", "b", "b.eq", "b.ne", "adrp", "add", "ldr", "str", "stp", "ldp", "mov", "movk", "movz", "orr", "sub", "fmov", "csel", "cset") or ann:
                    print(line + ("   " + ann if ann else ""))
                shown.add(k)
