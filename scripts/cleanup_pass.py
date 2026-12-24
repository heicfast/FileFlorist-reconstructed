#!/usr/bin/env python3
"""Cleanup pass after restructure: dedupe imports, move cross-module leftovers."""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from swift_decls import parse_decls

SRC = "/home/z/my-project/Sources"

# decls that ended up in TidyCore but belong to Tidy (from the evidence table)
CROSS_OUT = {  # name -> (tidy file)   [removed from TidyCore entirely]
    "WhyLines": "FolderView",
    "Payment": "SpendingView",
    "SortedFile": "AppModel",
    "Profile": "Profile",
}


def fix_imports_and_dedupe(path):
    text = open(path).read()
    lines = text.split("\n")
    # collect import region at top
    seen = set()
    out = []
    for ln in lines:
        m = re.match(r"^import\s+([A-Za-z_][A-Za-z0-9_]*)\s*$", ln.strip())
        if m:
            mod = m.group(1)
            if mod in seen:
                continue
            seen.add(mod)
            out.append(f"import {mod}")
        else:
            out.append(ln)
    open(path, "w").write("\n".join(out))


def move_cross():
    moved = {}
    core = os.path.join(SRC, "TidyCore")
    for fn in os.listdir(core):
        if not fn.endswith(".swift"):
            continue
        path = os.path.join(core, fn)
        text = open(path).read()
        decls = parse_decls(text)
        drop_ranges = []
        for d in decls:
            if d["name"] in CROSS_OUT and d["kind"] == "struct":
                drop_ranges.append((d["start"], d["end"], d["name"], d["text"]))
        if not drop_ranges:
            continue
        lines = text.split("\n")
        for (s, e, name, block) in sorted(drop_ranges, key=lambda x: -x[0]):
            tgt = CROSS_OUT[name]
            moved.setdefault(tgt, []).append(block)
            # delete lines s..e (and one following blank if present)
            del lines[s:e + 1]
            if s < len(lines) and lines[s].strip() == "":
                del lines[s]
        open(path, "w").write("\n".join(lines))
    # append moved blocks into the Tidy target files
    for tgt, blocks in moved.items():
        path = os.path.join(SRC, "Tidy", tgt + ".swift")
        if not os.path.exists(path):
            print("missing target", path)
            continue
        with open(path, "a") as f:
            f.write("\n\n" + "\n\n".join(blocks) + "\n")
        print(f"moved {len(blocks)} decl(s) -> Tidy/{tgt}.swift")


def main():
    move_cross()
    for module in ("Tidy", "TidyCore", "FloristWidgetFace", "FloristWidgets", "FloristBadges", "FloristReader"):
        d = os.path.join(SRC, module)
        if not os.path.isdir(d):
            continue
        for fn in os.listdir(d):
            if fn.endswith(".swift"):
                fix_imports_and_dedupe(os.path.join(d, fn))
    print("imports deduped")


if __name__ == "__main__":
    main()
