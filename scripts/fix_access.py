#!/usr/bin/env python3
"""fix_access.py — bring the sources' access levels to the binary's: run the
api_parity audit and drop `public` where the original has none.

  * a type public in our sources but not exported by the binary (its used
    members would be exported if it were public) -> internal, and so do all
    the `public` members of that type and of its nested types;
  * a member public in our sources but not exported -> internal, unless its
    name is used from another module (reported instead of changed, `--force`
    changes them too).

Usage: FF_REPO=<repo> python3 -I scripts/fix_access.py [--types] [--members] [--force] [--only REGEX]
   --types    only the type-level sweep      --members  only the member-level sweep
Prints every change (file:line) and the skipped members.
"""
import os, re, sys, glob, collections
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
argv = sys.argv[1:]
sys.argv = [a for a in argv if not a.startswith("--t") and a != "--members" and a != "--force"]  # api_parity's own flags
import api_parity as ap  # noqa: E402

DO_TYPES = "--members" not in argv
DO_MEMBERS = "--types" not in argv
FORCE = "--force" in argv
ONLY = re.compile(argv[argv.index("--only") + 1]) if "--only" in argv else None
REPO = ap.REPO

# names used from other modules: a member is skipped when another module spells `.name`
other = ""
for mod, folder in ap.MODS.items():
    if mod == ap.MODULE:
        continue
    for path in glob.glob(os.path.join(REPO, folder, "*.swift")):
        other += open(path, encoding="utf-8").read() + "\n"

edits = collections.defaultdict(list)   # rel file -> [(line, kind, what)]
skipped = []
if DO_TYPES:
    for p, (f, kw) in sorted(ap.over_types.items()):
        if ONLY and not ONLY.search(p):
            continue
        if p.split(".")[-1] in ("Listing", "Action"):
            continue     # (and these three are nested under their outer type in the original)
            continue     # public in the binary, nested under FileInspector (nesting fixed by hand)
        t = ap.src_types[p]
        edits[t[1]].append((t[4], "type", p))
        for (mp, name), lst in ap.src_members.items():
            if mp == p or mp.startswith(p + "."):
                for (_k, access, mf, ln) in lst:
                    if access == "public":
                        edits[mf].append((ln, "member", mp + "." + name))
        for np_, (mod, rel, kw2, access, ln) in ap.src_types.items():
            if np_ != p and np_.startswith(p + ".") and access == "public":
                edits[rel].append((ln, "type", np_))
if DO_MEMBERS:
    for f, p, name, kw, ln, why in ap.B:
        if ONLY and not ONLY.search(p + "." + name):
            continue
        used = re.search(r"\." + re.escape(name) + r"\b", other) is not None
        if used and not FORCE:
            skipped.append((f, ln, p, name))
            continue
        edits[f].append((ln, "member", p + "." + name))

PUB = re.compile(r"^(\s*)public\s+")
n = 0
for rel, items in sorted(edits.items()):
    path = os.path.join(REPO, "Sources", rel)
    lines = open(path, encoding="utf-8").read().split("\n")
    done = set()
    for ln, kind, what in items:
        if ln in done:
            continue
        done.add(ln)
        new = PUB.sub(lambda m: m.group(1), lines[ln - 1], count=1)
        if new == lines[ln - 1]:
            print(f"   unchanged? {rel}:{ln}  {lines[ln - 1].strip()[:80]}")
            continue
        lines[ln - 1] = new
        n += 1
        print(f"{kind:6s} {rel}:{ln}  {what.split('.', 1)[1]}")
    open(path, "w", encoding="utf-8").write("\n".join(lines))
print(f"\n{n} lines changed in {len(edits)} files")
for f, ln, p, name in skipped:
    print(f"skipped (used from another module): {f}:{ln}  {p[len(ap.MODULE) + 1:]}.{name}")
