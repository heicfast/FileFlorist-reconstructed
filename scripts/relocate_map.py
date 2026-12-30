"""relocate_map.py — for every top-level type declared in the reconstructed
Sources/<Module>/*.swift, which original .o unit (debug map) carries its
symbols. Prints the file -> unit mapping; files whose types all live in ONE
other unit are merge candidates (the original has no .o for them).

Usage: FF_REPO=<repo> python3 -I scripts/relocate_map.py [Module] [FileBasename]
"""
import sys, os, re, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn  # noqa: E402

ROOT = os.environ["FF_REPO"]
mod_filter = sys.argv[1] if len(sys.argv) > 1 else None
file_filter = sys.argv[2] if len(sys.argv) > 2 else None

b = ff_fn.Bin()
b.cache = ff_fn.load_cache()
g = ff_fn.debug_map(b)
unit_types = collections.defaultdict(set)   # unit -> set of top-level type names
for (mod, base), fns in g.items():
    if mod is None:
        continue
    for f in fns:
        m = re.match(r"(?:static |final |public |private |fileprivate |internal |@objc |@\w+ )*\(?(?:convenience )?(?:TidyCore|Tidy)\.([A-Za-z_][A-Za-z0-9_]*)", f["name"])
        if m:
            unit_types[(mod, base)].add(m.group(1))
type_units = collections.defaultdict(set)
for (mod, base), names in unit_types.items():
    for n in names:
        type_units[(mod, n)].add(base)

DECL = re.compile(r"^(?:@\w+(?:\([^)]*\))?\s+)*(?:public |internal |private |fileprivate |final |open )*(?:struct|class|enum|actor|protocol) ([A-Za-z_][A-Za-z0-9_]*)", re.M)
EXT = re.compile(r"^(?:public |private |fileprivate |internal )?extension ([A-Za-z_][A-Za-z0-9_\.]*)", re.M)
units = sorted(k[1] for k in g if k[0] == mod_filter and k[1]) if mod_filter else []
for mod in ([mod_filter] if mod_filter else ["TidyCore", "Tidy"]):
    d = os.path.join(ROOT, "Sources", mod)
    for fn in sorted(os.listdir(d)):
        if not fn.endswith(".swift"):
            continue
        base = fn[:-6]
        if file_filter and base != file_filter:
            continue
        if base in units:
            continue
        text = open(os.path.join(d, fn), encoding="utf8").read()
        print(f"\n== Sources/{mod}/{fn}  (no original .o)")
        for m in DECL.finditer(text):
            t = m.group(1)
            print(f"   {t:28s} -> {sorted(type_units.get((mod, t), []))}")
        for m in EXT.finditer(text):
            t = m.group(1).split(".")[-1]
            print(f"   extension {t:17s} -> {sorted(type_units.get((mod, t), []))}")
