#!/usr/bin/env python3
"""priv_audit.py -- access-level audit: which declarations the ORIGINAL binary
shows as `private`/`fileprivate` (mangled with a private discriminator,
`Tidy.(Name in _8EE5...)`) and whether the reconstructed sources declare them
the same way -- and the reverse: source `private` declarations the binary does
not show as private.

A private discriminator identifies the declaring FILE: every function symbol
carrying ` in _DISC)` is in that file's unit (debug map), so DISC -> unit.
Covers top-level and nested nominal types ("type metadata accessor for") and
members (functions / properties: `Tidy.Type.(member in _DISC)(...)`).

Usage: FF_REPO=<repo> python3 -I priv_audit.py [--module Tidy]
"""
import os, re, sys, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn  # noqa: E402

ROOT = os.environ.get("FF_REPO") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[1:]
MODULE = args[args.index("--module") + 1] if "--module" in args else None

b = ff_fn.Bin(os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"))
b.cache = ff_fn.load_cache()
groups = ff_fn.debug_map(b)

# every declaration is located through the debug-map FUNCTIONS (each has a unit)
disc2unit = {}
RE_TYPE = re.compile(r"type metadata accessor for (?P<mod>\w+)\.(?:(?P<parents>[\w.]+?)\.)?\((?P<name>\w+) in _(?P<disc>[0-9A-Fa-f]+)\)")
RE_MEM = re.compile(r"^(?P<mod>\w+)\.(?:(?P<parents>[\w.]+?)\.)?\((?P<name>\w+) in _(?P<disc>[0-9A-Fa-f]+)\)(?P<rest>[^ ].*)$")
priv_types = {}     # (mod, parents, name, disc) -> unit
priv_members = {}    # (mod, parents, name, disc, rest) -> unit
for (mod, base), fns in groups.items():
    for f in fns:
        if not f["addr"]:
            continue
        unit = (mod, base)
        d = b.cache.get(f["name"], f["name"])
        for m in RE_TYPE.finditer(d):
            for mm in re.finditer(r" in _([0-9A-Fa-f]{8,})\)", d):
                disc2unit.setdefault(mm.group(1), unit)
            parents = m.group("parents") or ""
            priv_types[(m.group("mod"), parents, m.group("name"), m.group("disc"))] = unit
        m = RE_MEM.match(d)
        if m:
            for mm in re.finditer(r" in _([0-9A-Fa-f]{8,})\)", d):
                disc2unit.setdefault(mm.group(1), unit)
            parents = m.group("parents") or ""
            priv_members[(m.group("mod"), parents, m.group("name"), m.group("disc"), m.group("rest"))] = unit
print(f"{len(priv_types)} private types, {len(priv_members)} private members, "
      f"{len(disc2unit)} discriminator->file mappings", file=sys.stderr)

SRC = os.path.join(ROOT, "Sources")
unit_files = {}
for mod in sorted(os.listdir(SRC)):
    for fn in sorted(os.listdir(os.path.join(SRC, mod))):
        if fn.endswith(".swift"):
            unit_files[(mod, fn[:-6])] = os.path.join(SRC, mod, fn)
file_text = {}


def read(unit):
    if unit not in file_text:
        file_text[unit] = open(unit_files[unit], encoding="utf8").read() if unit in unit_files else ""
    return file_text[unit]


def strip_comments(t):
    return re.sub(r"//[^\n]*", "", t)


PRIV = r"(?:private |fileprivate )"

# A. binary-private TYPES vs source declarations
print("\n== A. private TYPES in the binary vs source")
bad = []
nA = 0
nSynthCK = 0
for (mod, parents, name, disc), unit in sorted(priv_types.items()):
    if not unit or unit not in unit_files:
        bad.append((mod, parents, name, disc, f"file of _{disc[:8]}… not in Sources ({unit})"))
        continue
    src = strip_comments(read(unit))
    if name == "CodingKeys" and not re.search(r"\b" + PRIV + r"?enum CodingKeys\b", src):
        # synthesized: the compiler makes every synthesized CodingKeys `private`
        # (probe: a public struct with only public stored properties still mangles
        # `S.(CodingKeys in _...)`), so a discriminator here says nothing about
        # the source unless the unit declares CodingKeys itself
        nSynthCK += 1
        continue
    nA += 1
    if parents:
        ok = re.search(PRIV + r"(?:final )?(struct|enum|class|actor) " + re.escape(name) + r"\b", src)
        if not ok:
            bad.append((mod, parents, name, disc, f"{unit[0]}/{unit[1]}: `private` missing on nested type {parents}.{name}"))
    else:
        # any top-level declaration (no indentation), private or not
        m = re.search(r"^(" + PRIV + r")?((?:@\w+(?:\([^)\n]*\))?\s+)*)(?:final )?(struct|enum|class|actor) " + re.escape(name) + r"\b", src, re.M)
        if not m:
            bad.append((mod, parents, name, disc, f"{unit[0]}/{unit[1]}: type {name} NOT DECLARED in that file"))
        elif not m.group(1):
            bad.append((mod, parents, name, disc, f"{unit[0]}/{unit[1]}: `private` missing on {m.group(3)} {name}"))
for mod, parents, name, disc, msg in bad:
    print(f"  {mod}.{parents + '.' if parents else ''}({name} in _{disc[:8]}…): {msg}")
print(f"  {len(bad)} problems / {nA} private types checked ({nSynthCK} synthesized CodingKeys skipped)")

# B. binary-private MEMBERS vs source
print("\n== B. private MEMBERS in the binary that the source does not declare private")
bad2, seen = [], set()
for (mod, parents, name, disc, rest), unit in sorted(priv_members.items(), key=lambda kv: (str(kv[1]), kv[0])):
    if (mod, parents, name, disc) in seen:
        continue
    seen.add((mod, parents, name, disc))
    if not unit or unit not in unit_files:
        continue
    src = strip_comments(read(unit))
    ok = False
    for kw in ("func", "var", "let", "init", "subscript"):
        if re.search(r"\b" + PRIV + kw + r"[\(<\s]" + (r"" if kw in ("init", "subscript") else re.escape(name) + r"\b"), src):
            ok = True
    if not ok:
        bad2.append((mod, parents, name, disc, unit, rest))
for mod, parents, name, disc, unit, rest in bad2:
    print(f"  {mod}.{parents}.{name}{rest[:24]}  (in _{disc[:8]}…): {unit[0]}/{unit[1]}")
print(f"  {len(bad2)} problems / {len(seen)} private members checked")

# C. reverse: source `private`/`fileprivate` declarations without a private symbol in the binary
print("\n== C. source `private` declarations that the binary does NOT show as private (unreferenced members may be stripped)")
priv_names = collections.defaultdict(set)
for (mod, parents, name, disc) in priv_types:
    priv_names[mod].add(name)
for (mod, parents, name, disc, rest) in priv_members:
    priv_names[mod].add(name)
rev = []
for unit, path in sorted(unit_files.items()):
    mod = unit[0]
    if MODULE and mod != MODULE:
        continue
    src = strip_comments(open(path, encoding="utf8").read())
    for m in re.finditer(r"^(" + PRIV + r")((?:@\w+(?:\([^)\n]*\))?\s+)*)(struct|enum|class|actor|protocol|func|var|let) (\w+)", src, re.M):
        if m.group(4) not in priv_names[mod]:
            rev.append((unit, "top-level " + m.group(3), m.group(4)))
    for m in re.finditer(r"^\s+(" + PRIV + r")(func|var|let) (\w+)", src, re.M):
        if m.group(3) not in priv_names[mod]:
            rev.append((unit, "member " + m.group(2), m.group(3)))
for unit, kind, name in rev:
    print(f"  {unit[0]}/{unit[1]}: private {kind} {name}")
print(f"  {len(rev)} source-private declarations without a private symbol")
