#!/usr/bin/env python3
"""Compare stored-property mutability (let/var) in the reconstructed source
with the FieldRecord flags (bit 1 = isVar) of the original binary's
__swift5_fieldmd, for every nominal type of TidyCore / Tidy / FloristWidgets*.

Usage: python3 -I var_parity.py [--json OUT] [--types T1,T2]
   exit status 1 when any mismatch was found
"""
import sys, os, re, json, glob
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fieldflags as ff

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

DECL = re.compile(r'^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:public\s+|private\s+|fileprivate\s+|internal\s+|package\s+|open\s+|final\s+|'
                  r'required\s+|indirect\s+|nonisolated\s+|@MainActor\s+|@Observable\s+|@Model\s+|@preconcurrency\s+)*'
                  r'(struct|class|enum|actor|extension)\s+([A-Za-z_][A-Za-z0-9_]*)')
# a stored property directly inside a type body (no func/init/subscript)
PROP = re.compile(r'^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|private|fileprivate|internal|package|static|final|lazy|weak|'
                  r'nonisolated|nonisolated\(unsafe\)|override|dynamic|@objc)\s+)*(let|var)\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?::|=|\{|$)')


def strip_comments(line):
    # remove // comments not inside strings (good enough for declarations)
    in_str = False
    out = []
    i = 0
    while i < len(line):
        c = line[i]
        if c == '"' and (i == 0 or line[i - 1] != "\\"):
            in_str = not in_str
        if not in_str and line.startswith("//", i):
            break
        out.append(c)
        i += 1
    return "".join(out)


def parse_file(path):
    """-> list of (qualified path list, kind, [(let/var, name)]) for every nominal type body."""
    lines = open(path, encoding="utf8", errors="replace").read().split("\n")
    result = []
    stack = []  # entries: [name, kind, depth_at_open, props]
    depth = 0
    pending = None
    for lineno, raw in enumerate(lines, 1):
        line = strip_comments(raw)
        # property detection happens before brace counting so the depth is "inside body"
        if stack and not re.match(r'^\s*(?:@\w+\s+)*(?:public\s+|private\s+|override\s+|static\s+|final\s+)*func\s', line) \
                and not re.match(r'^\s*(init|subscript)\b', line):
            top = stack[-1]
            # relative depth: 0 means directly in the body (observers/functions add depth)
            if depth == top[2]:
                m = PROP.match(line)
                if m and not re.search(r'\bfunc\b', line):
                    # computed property: brace body with no '=' and a ':' type before '{'
                    head = line
                    computed = "{" in head and "=" not in head.split("{")[0]
                    if m.group(2) in ("willSet", "didSet"):
                        pass
                    else:
                        top[3].append((m.group(1), m.group(2), computed, lineno))
        dm = DECL.match(line)
        # count braces
        for ch in line:
            if ch == "{":
                depth += 1
                if dm:
                    pending = [dm.group(2), dm.group(1), depth, []]
                    stack.append(pending)
            elif ch == "}":
                depth -= 1
                if stack and depth == stack[-1][2] - 1:
                    name, kind, _, props = stack.pop()
                    path = ".".join([p[0] for p in stack] + [name])
                    result.append((path, kind, props))
    return result


def main():
    want = set()
    if "--types" in sys.argv:
        want = set(sys.argv[sys.argv.index("--types") + 1].split(","))
    src = {}
    for module_dir in ("Sources/TidyCore", "Sources/Tidy", "FloristWidgets", "Tests"):
        if not os.path.isdir(os.path.join(ROOT, module_dir)):
            continue
        for path in glob.glob(os.path.join(ROOT, module_dir, "**", "*.swift"), recursive=True):
            if "/stubs/" in path or "__linux_shim" in path:
                continue
            mod = module_dir.split("/")[-1] if module_dir.startswith("Sources") else os.path.basename(os.path.dirname(path)) or module_dir
            mod = {"TidyCore": "TidyCore", "Tidy": "Tidy"}.get(mod, mod)
            for path_, kind, props in parse_file(path):
                full = mod + "." + path_
                key = re.sub(r"\.<anonymous>\.", ".", full)
                src.setdefault(key, []).append((path, kind, props))
    bad = 0
    missing = 0
    checked = 0
    report = []
    by_name = {}
    for key in src:
        by_name.setdefault(key.split(".")[-1], []).append(key)
    own_names = {}
    for tname, recs, fdkind in ff.descriptors():
        if not tname or "." not in tname:
            continue
        if fdkind == 2 or "CodingKeys" in tname:   # FieldDescriptorKind 2 = enum cases (immutable); CodingKeys is synthesized
            continue
        key = re.sub(r"\.<anonymous>\.", ".", tname)
        if "<" in key or key.startswith("?") or any(ord(c) < 32 or ord(c) > 126 for c in key):
            continue
        if want and not any(w in key for w in want):
            continue
        if not any(key.startswith(m) for m in ("TidyCore.", "Tidy.", "FloristWidgets", "Badges", "Reader", "WidgetFace")):
            continue
        own = own_names.get(key)
        if own is None:
            own = key.split(".")[-1]
        cands = src.get(key) or []
        if not cands and len(by_name.get(own, [])) == 1:
            cands = src[by_name[own][0]]
        # field -> let/var from every candidate declaration (extensions merge)
        srcflags = {}
        for path, kind, props in cands:
            for lv, name, computed, lineno in props:
                if not computed:
                    srcflags.setdefault(name, (lv, os.path.relpath(path, ROOT), path, lineno))
        for f, fl, _ in recs:
            if f.startswith("$__lazy_storage_$_") or "$" in f:   # @Observable macro storage
                continue
            bvar = bool(fl & 2)
            checked += 1
            # Wrapper storage names: `var name` stores `_name`, a private wrapped
            # `var _name` stores `__name` (naming parity is tracked separately).
            hit = srcflags.get(f)
            for cand in (f[2:], f[1:], "_" + f, f[:1] + "_" + f[1:] if f.startswith("_") else f):
                if hit is None and len(cand) > 1:
                    hit = srcflags.get(cand)
            if hit is None:
                missing += 1
                report.append(("missing", tname, f, "var" if bvar else "let", ""))
                continue
            lv, where, spath, lineno = hit
            if (lv == "var") != bvar:
                bad += 1
                report.append(("mismatch", tname, f, "var" if bvar else "let", "%s in %s:%d" % (lv, where, lineno)))
    for r in report:
        print("%-9s %-50s %-28s binary=%-4s %s" % (r[0], r[1][:50], r[2], r[3], r[4]))
    print("== checked %d fields: %d let/var mismatches, %d not found in source" % (checked, bad, missing))
    if "--json" in sys.argv:
        json.dump(report, open(sys.argv[sys.argv.index("--json") + 1], "w"), indent=1)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
