#!/usr/bin/env python3
"""cstr_gap.py — the inverse of lit_audit.py: which of the ORIGINAL binary's
__cstring / __oslogstring strings (16+ bytes, printable, UTF-8) are absent from
the reconstructed sources, grouped by the original .o unit (debug map) whose
functions reference them.

Usage: FF_REPO=<repo> python3 -I cstr_gap.py [--min N] [--unit NAME] [--all]
Output: per unit `missing/total` then the missing strings with the first
function (address + demangled name) that references each.
"""
import os, re, sys, struct, collections, bisect
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn  # noqa: E402

ROOT = os.environ.get("FF_REPO") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIN = 16
args = sys.argv[1:]
unit_filter = None
show_all = False
if "--unit" in args:
    unit_filter = args[args.index("--unit") + 1]
show_all = "--all" in args

b = ff_fn.Bin(os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"))
b.cache = ff_fn.load_cache()

# ---- 1. all source text (comments stripped roughly)
src_text = ""
for mod in sorted(os.listdir(os.path.join(ROOT, "Sources"))):
    d = os.path.join(ROOT, "Sources", mod)
    for fn in sorted(os.listdir(d)):
        if fn.endswith(".swift"):
            src_text += open(os.path.join(d, fn), encoding="utf8").read() + "\n"


def unescape(m):
    raw, body = m.group(1), m.group(2)
    if raw:
        return body
    try:
        return body.encode("utf-8").decode("unicode_escape").encode("latin1").decode("utf-8")
    except Exception:
        return body


class _M:
    """Stand-in for a re match: group(1) the raw marker, group(2) the body."""
    def __init__(self, raw, body):
        self._g = (raw, body)

    def group(self, i):
        return self._g[i - 1]


def ml(body, raw):
    """A multi-line literal's value before escapes: the newline after the
    opening delimiter goes, and so does the indentation of the closing line
    from every content line (Swift's rule); the last content line keeps its
    newline."""
    if body.startswith("\n"):
        body = body[1:]
    lines = body.split("\n")
    if not lines[-1].strip():
        indent = lines[-1]
        body = "\n".join(ln[len(indent):] if ln.startswith(indent) else ln.lstrip() for ln in lines[:-1]) + "\n"
    return _M(raw, body)


lits = set(m.group(0) for m in re.finditer(r'#{0,2}"((?:[^"\\\n]|\\.)*)"', src_text))
lits_unescaped = set()
for l in lits:
    m = re.match(r'(#{0,2})"(.*)"$', l, re.S)
    lits_unescaped.add(unescape(m))
# multi-line literals (""" … """ / #""" … """) hold real newlines; the
# single-line pattern above only sees their empty opening quotes.
for m in re.finditer(r'(#{0,2})"""((?:[^\\]|\\.)*?)"""', src_text, re.S):
    lits_unescaped.add(unescape(ml(m.group(2), m.group(1))))
# also literal segments of interpolations
segs = set()
for l in lits_unescaped:
    for s in re.split(r"\\\([^)]*\)", l):
        if len(s.strip()) >= 12:
            segs.add(s.strip())
raw_concat = "\x00".join(sorted(lits_unescaped)) + "\x00" + "\x00".join(sorted(segs))

# ---- 2. cstrings in the binary
cs_strings = {}  # addr -> string
for segname, sectname, addr, size, offset, flags, r1, r2 in b.sects:
    if sectname in ("__cstring", "__oslogstring"):
        o = offset
        end = offset + size
        while o < end:
            e = b.data.find(b"\0", o, end)
            if e < 0:
                break
            s = b.data[o:e]
            if len(s) >= MIN:
                try:
                    t = s.decode("utf8")
                    if t.isprintable() or "\n" in t or "\t" in t:
                        cs_strings[addr + (o - offset)] = t
                except UnicodeDecodeError:
                    pass
            o = e + 1
print(f"{len(cs_strings)} cstrings of {MIN}+ bytes in the original", file=sys.stderr)

# ---- 3. map cstring -> referencing functions via debug-map + adrp/add scan
groups = ff_fn.debug_map(b)
import capstone  # noqa: E402
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
md.detail = True
cs_addrs = sorted(cs_strings)
first_ref = {}   # cs addr -> (unit, fn addr, fn name)
unit_total = collections.Counter()
unit_missing = collections.defaultdict(list)
for (mod, base), fns in groups.items():
    if mod is None:
        continue
    unit = f"{mod}/{base}"
    if unit_filter and unit_filter not in unit:
        continue
    unit_strings = {}
    for fn in fns:
        addr, size = fn["addr"], fn["size"]
        if not addr or not size or size > 200000:
            continue
        o = b.vm2off(addr)
        if o is None:
            continue
        pages = {}
        for ins in md.disasm(b.data[o:o + size], addr):
            m, ops = ins.mnemonic, ins.operands
            if m == "adrp" and len(ops) == 2:
                pages[ops[0].reg] = ops[1].imm
            elif m == "add" and len(ops) == 3 and ops[1].type == capstone.arm64.ARM64_OP_REG and ops[2].type == capstone.arm64.ARM64_OP_IMM and ops[1].reg in pages:
                t = pages[ops[1].reg] + ops[2].imm
                i = bisect.bisect_left(cs_addrs, t)
                if i < len(cs_addrs) and cs_addrs[i] == t:
                    if t not in unit_strings:
                        unit_strings[t] = (addr, fn["name"])
    for t, (fa, nm) in unit_strings.items():
        s = cs_strings[t]
        unit_total[unit] += 1
        present = (s in lits_unescaped) or (s in segs) or (s in raw_concat)
        if not present:
            unit_missing[unit].append((t, fa, nm))

rows = sorted(unit_missing.items(), key=lambda kv: -len(kv[1]))
tot_m = sum(len(v) for _, v in rows)
tot_t = sum(unit_total.values())
print(f"# units {len(unit_total)}; strings referenced {tot_t}; missing from sources {tot_m} ({tot_m / max(tot_t, 1):.0%})")
for unit, miss in rows:
    if not show_all and unit_filter is None and len(miss) < 3:
        continue
    print(f"\n== {unit}  missing {len(miss)}/{unit_total[unit]}")
    for t, fa, nm in sorted(miss, key=lambda x: x[1]):
        s = cs_strings[t]
        print(f"   0x{t:x} <- 0x{fa:x} {nm[:90]}")
        print(f"        {s[:200]!r}")
