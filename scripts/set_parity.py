#!/usr/bin/env python3
"""set_parity.py — every static Set<String>/[String] literal of the original
(the `__StaticArrayStorage` object its one-time initializer reads) against the
same-named `static let` in the reconstructed sources. Reports sets whose
elements differ, with the binary's list.
Usage: FF_REPO=<repo> python3 -I scripts/set_parity.py [name-substring] [--all]
"""
import os, re, sys, struct, glob
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402
import capstone  # noqa: E402

ROOT = os.environ["FF_REPO"]
args = sys.argv[1:]
filt = next((a for a in args if not a.startswith("--")), "")
SHOW_ALL = "--all" in args
b = ff_fn.Bin(os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"))
b.cache = ff_fn.load_cache()
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
md.detail = True
A = capstone.arm64


import const_array as CA  # noqa: E402


def dump_array(addr):
    arr = CA.decode_array(addr)
    if isinstance(arr, tuple):
        # a NONSTRING element (an element the decoder could not read) — keep the rest
        o = CA.b.vm2off(addr)
        w0, w1, count, capf = CA.w_at(addr, 4)
        if w0 != 0x8010000000000002 or count == 0 or (capf >> 1) != count:
            return None
        out = []
        for i in range(count):
            kind, val = CA.decode_string(addr + 32 + 16 * i)
            out.append(val if kind else "?")
        return out
    return arr


groups = ff_fn.debug_map(b)
inits = {}
for (mod, base), fns in groups.items():
    for f in fns:
        m = re.match(r"one-time initialization function for (.+)$", f["name"])
        if m and f["size"]:
            inits.setdefault(m.group(1), []).append((f["addr"], f["size"], f"{mod}/{base}"))

src_text = ""
for path in glob.glob(os.path.join(ROOT, "Sources", "*", "*.swift")):
    src_text += open(path, encoding="utf8").read() + "\n"


def source_set(name):
    m = re.search(r"static let " + re.escape(name) + r"\s*:\s*(?:Set<String>|\[String\])\s*=\s*\[(.*?)\]", src_text, re.S)
    if not m:
        return None
    body = re.sub(r"//[^\n]*", "", m.group(1))
    return [s for s in re.findall(r'"((?:[^"\\]|\\.)*)"', body)]


def unit_file(unit):
    mod, base = unit.split("/")
    return os.path.join(ROOT, "Sources", mod, base + ".swift")


def source_set(name, unit=None):
    if unit and os.path.exists(unit_file(unit)):
        text = open(unit_file(unit), encoding="utf8").read()
    else:
        text = src_text
    m = re.search(r"static let " + re.escape(name) + r"\s*:\s*(?:Set<String>|\[String\])\s*=\s*\[(.*?)\]", text, re.S)
    if not m and unit:
        return source_set(name, None)
    if not m:
        return None
    body = re.sub(r"//[^\n]*", "", m.group(1))
    return [s for s in re.findall(r'"((?:[^"\\]|\\.)*)"', body)]


rows = []
for name, sites in sorted(inits.items()):
    if filt and filt not in name:
        continue
    arrays = []
    for fa, size, unit in sites[:1]:
        o = b.vm2off(fa)
        pages = {}
        for ins in md.disasm(b.data[o:o + size], fa):
            ops = ins.operands
            if ins.mnemonic == "adrp" and len(ops) == 2:
                pages[ops[0].reg] = ops[1].imm
            elif ins.mnemonic == "add" and len(ops) == 3 and ops[1].type == A.ARM64_OP_REG and ops[2].type == A.ARM64_OP_IMM and ops[1].reg in pages:
                arr = dump_array(pages[ops[1].reg] + ops[2].imm)
                if arr is not None:
                    arrays.append(arr)
    ours = source_set(name, sites[0][2])
    rows.append((name, sites[0][2], arrays, ours))

same = differ = missing = 0
for name, unit, arrays, ours in rows:
    flat = [x for a in arrays for x in a if x is not None]
    if not arrays:
        continue
    if ours is None:
        if SHOW_ALL:
            print(f"-- {name} ({unit}): {len(arrays)} array(s) in the binary, no static let in the sources: " + " | ".join(" ".join(a) for a in arrays)[:300])
        continue
    bin_set = set(flat)
    if set(ours) == bin_set:
        same += 1
        continue
    differ += 1
    extra = sorted(set(ours) - bin_set)
    lacking = sorted(bin_set - set(ours))
    print(f"!= {name} ({unit}): ours {len(ours)} / binary {len(flat)} in {len(arrays)} array(s)")
    print(f"     invented in ours : {extra}")
    print(f"     missing from ours: {lacking}")
    if True:
        print(f"     binary arrays    : {' | '.join(' '.join(x or '?' for x in a) for a in arrays)}")
print(f"# statics compared: same {same}, differ {differ}; binary statics with no source literal: {sum(1 for r in rows if r[2] and r[3] is None)}")
