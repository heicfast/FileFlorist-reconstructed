#!/usr/bin/env python3
"""ff_unit.py — every function of one original .o unit (debug-map group) in
address order, names shortened; the closure numbering inside each body getter
is the source order of the original code.

Usage: FF_REPO=<repo> python3 -I scripts/ff_unit.py Module/File [--all] [--grep REGEX]
         --all   include compiler-generated noise (witnesses, thunks, resumes…)
Output: address size  name
"""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn  # noqa: E402

NOISE = re.compile(r"specialization|resume partial|outlined|witness|metadata|descriptor|"
                  r"partial apply|thunk|accessor|initialization expression|unsafeMutable|lazy |"
                  r"key path|reabstraction|destructive import|enum tag|EnumTag|destruct|"
                  r"outlined (init|copy|destroy|assign|consume)|merge|value witness|"
                  r"protocol conformance|extension descriptor|type accessor|reflection|"
                  r"field offset|getter|setter|modify|initializer|__derived_enum_equals|__derived_struct_equals")

args = sys.argv[1:]
show_all = "--all" in args
grep = None
if "--grep" in args:
    grep = re.compile(args[args.index("--grep") + 1])
    args = [a for i, a in enumerate(args) if i not in (args.index("--grep"), args.index("--grep") + 1)]
unit = args[0]


def short(name, width=200):
    n = re.sub(r"\s+", " ", name)
    n = n.replace("<<opaque return type of (extension in SwiftUI):SwiftUI.View.", "")
    n = re.sub(r" -> some>>\.0", "", n)
    n = re.sub(r"FoundationModels\.", "FM.", n)
    n = re.sub(r"Foundation\.", "", n)
    n = re.sub(r"SwiftUI\.", "", n)
    n = re.sub(r"Swift\.", "", n)
    n = re.sub(r"TidyCore\.", "TC.", n)
    n = re.sub(r"_91AA5A132A687AA62DC0AB03724E3C0C", "_PV", n)
    return n[:width]


def main():
    b = ff_fn.Bin()
    b.cache = ff_fn.load_cache()
    groups = ff_fn.debug_map(b)
    rows = []
    seen = set()
    for (mod, base), fns in groups.items():
        if mod is None:
            continue
        key = f"{mod}/{base}"
        if key != unit and base != unit and not base.startswith(unit):
            continue
        for fn in fns:
            a = fn["addr"]
            if not a or a in seen:
                continue
            seen.add(a)
            rows.append((a, fn["size"], fn["name"]))
    rows.sort()
    for a, size, name in rows:
        if not show_all and NOISE.search(name):
            continue
        if grep and not grep.search(name):
            continue
        print(f"0x{a:x} {size:6d}  {short(name)}")


if __name__ == "__main__":
    main()
