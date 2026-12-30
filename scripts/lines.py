#!/usr/bin/env python3
"""lines.py [--module M] [--unit U] [--tsv] — the ORIGINAL source line of every
MainActor executor check in the binary. The compiler passes (StaticString file,
UInt32 line, executor, flags) to swift_task_reportUnexpectedExecutor from each
@MainActor-inherited closure / MainActor.assumeIsolated / isolated-closure
conversion; the StaticString's second word is the file's length (ff_fn shows it
as "LINE 18" — that is the length of "Tidy/Browser.swift", the real line is w3).

    FF_REPO=$PWD python3 -I scripts/lines.py --unit Browser
    ... --tsv > analysis/LINES.tsv
"""
import os, re, sys, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn, capstone

ROOT = os.environ.get("FF_REPO") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[1:]
def opt(n): return args[args.index(n) + 1] if n in args else None
MOD, UNIT, TSV = opt("--module"), opt("--unit"), "--tsv" in args
b = ff_fn.Bin(os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"))
b.cache = ff_fn.load_cache()
g = ff_fn.debug_map(b)
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN); md.detail = True
rows = []
for (mod, base), fns in g.items():
    if MOD and mod != MOD: continue
    if UNIT and base != UNIT: continue
    for f in fns:
        a, s = f["addr"], f["size"]
        if not a or not s or f["stab"] != "FUN": continue
        o = b.vm2off(a)
        if o is None: continue
        regs = {}
        for ins in md.disasm(b.data[o:o + s], a):
            m = re.match(r"mov\s+(w\d+), #(0x[0-9a-f]+|\d+)$", f"{ins.mnemonic} {ins.op_str}")
            if m: regs[m.group(1)] = ("imm", int(m.group(2), 0)); continue
            m = re.match(r"adrp\s+(x\d+), (.+)$", f"{ins.mnemonic} {ins.op_str}")
            if m: regs[m.group(1)] = ("adrp", int(m.group(2).lstrip("#"), 0)); continue
            m = re.match(r"add\s+(x\d+), (x\d+), #(0x[0-9a-f]+|\d+)$", f"{ins.mnemonic} {ins.op_str}")
            if m and regs.get(m.group(2), ("",))[0] in ("adrp", "addr"):
                k, v = regs[m.group(2)]
                regs[m.group(1)] = ("addr", v + int(m.group(3), 0)); continue
            if ins.mnemonic == "bl" and ins.operands[0].type == capstone.arm64.ARM64_OP_IMM:
                t = ins.operands[0].imm
                if t == 0x1005fb2dc:
                    file = regs.get("x0"); line = regs.get("w3")
                    fn = None
                    if file and file[0] == "addr":
                        p = file[1]
                        of = b.vm2off(p)
                        if of is not None:
                            e = b.data.find(b"\0", of, of + 200)
                            fn = b.data[of:e].decode("utf8", "replace")
                    rows.append((fn or "?", line[1] if line else 0, mod, base, a, f["name"]))
if TSV:
    for r in sorted(rows, key=lambda r: (r[0], r[1], r[4])):
        print("\t".join(str(x) for x in r))
else:
    by = collections.defaultdict(list)
    for fn, line, mod, base, a, name in rows:
        by[(fn, base)].append((line, a, name))
    for (fn, base), v in sorted(by.items()):
        print(f"== {fn}  ({base}; {len(v)} checks; lines {min(x[0] for x in v)}–{max(x[0] for x in v)})")
        for line, a, name in sorted(v):
            short = re.sub(r"<<opaque return type of \(extension in SwiftUI\):SwiftUI\.View\.[^ ]* -> some>>\.0", "…", name)
            i = short.find(" in ")
            print(f"   L{line:5d}  0x{a:x}  {short[:i if i > 0 else 120][:120]}")
