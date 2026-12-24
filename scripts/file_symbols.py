#!/usr/bin/env python3
"""Build per-file symbol inventories from the address-sorted demangled dump.

Strategy:
- The demangled dump's first 115 lines are the .o paths in alphabetical (link) order.
- The remaining ~50k lines are symbols sorted by address; symbols of one .o are
  contiguous (the linker lays out per-object sections in link order).
- We assign each symbol line to a TidyCore/Tidy type via regex, map type -> file
  with FF_FILE_MAP.json, and then walk the sequence: the dominant file of a
  growing run of symbols identifies the group boundary.
Output: analysis/FF_FILE_SYMBOLS.json  {file: [symbol lines]}
"""
import json, re, sys
from collections import defaultdict, Counter

DEM = "/home/z/my-project/analysis/ffmain_demangled.txt"
FMAP = "/home/z/my-project/analysis/FF_FILE_MAP.json"

lines = open(DEM, errors="replace").read().split("\n")
oso = [l.split("/")[-1][:-2] for l in lines if l.endswith(".o") and "/Objects-normal/" in l]
print(f"object files: {len(oso)}")

fm = json.load(open(FMAP))
# type name -> file (module prefix stripped is fine; we key on last component too)
type2file = {}
for mod, files in fm.items():
    for f, types in files.items():
        for t in types:
            # t like "Tidy.AppModel" / "TidyCore.ReaderHelper"
            last = t.split(".")[-1]
            if last and last.isidentifier():
                type2file.setdefault(last, f"{mod}/{f}")

sym_start = max((i for i, l in enumerate(lines) if l.endswith(".o") and "/Objects-normal/" in l)) + 1
syms = lines[sym_start:]
print(f"symbol lines: {len(syms)}")

TIDY_RE = re.compile(r"(?:TidyCore|Tidy)\.([A-Za-z_][A-Za-z0-9_]*)")

def file_of(sym):
    """Best-effort file attribution for one symbol line."""
    # skip machinery lines
    ts = TIDY_RE.findall(sym)
    if not ts:
        return None
    # prefer types that have a direct map; prefer non-protocol-conformance names
    cands = [t for t in ts if t in type2file]
    if not cands:
        return None
    return type2file[cands[0]]

# Walk symbols; maintain current file = dominant unmapped-window attribution.
# Since files are contiguous and alphabetical by .o name, use a simpler approach:
# assign each symbol its file via type map; then segment: a change in the
# smoothed majority file marks a boundary. Files with zero mapped symbols fall
# between neighbors; we assign boundary-adjacent unknowns by nearest known.
assigned = []
for s in syms:
    assigned.append((s, file_of(s)))

known = [(i, f) for i, (s, f) in enumerate(assigned) if f]
print(f"mapped symbols: {len(known)} / {len(syms)}")

# Segment by runs: file changes are only valid if the new file is DIFFERENT and
# not seen again within a window (noise from cross-file references).
# Simple majority smoothing with window 25:
import statistics
if not known:
    print("no mapped symbols?!")
    sys.exit(1)

# build per-file symbol groups with boundary detection
groups = []  # list of (file, start_idx, end_idx)
cur_file, cur_start = known[0][1], known[0][0]
last_seen = {cur_file: cur_start}
SW = 30
for k, (i, f) in enumerate(known):
    if f != cur_file:
        # lookahead: is f sustained for the next few knowns?
        nxt = known[k : k + 4]
        votes = Counter(x[1] for x in nxt)
        if votes.get(f, 0) >= 2 or (nxt and votes.most_common(1)[0][1] >= 2 and votes.most_common(1)[0][0] != cur_file):
            groups.append((cur_file, cur_start, i - 1))
            cur_file, cur_start = f, i
    last_seen[f] = i
groups.append((cur_file, cur_start, known[-1][0]))
print(f"raw groups: {len(groups)}")

# Merge/repair: enforce alphabetical adjacency is NOT needed; just dump.
out = defaultdict(list)
for f, a, b in groups:
    for i in range(a, b + 1):
        s, ff = assigned[i]
        if s.strip():
            out[f].append(s)

result = {f: syms for f, syms in sorted(out.items())}
json.dump(result, open("/home/z/my-project/analysis/FF_FILE_SYMBOLS.json", "w"), indent=0)
for f, syms in result.items():
    print(f"{len(syms):6d}  {f}")
