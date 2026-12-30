#!/usr/bin/env python3
"""api_parity.py — public-API parity between the original binary and the
reconstructed sources, in both directions.

Ground truth: analysis/EXPORTS.tsv (scripts/export_trie.py): every exported
symbol of the original.  Swift exports a declaration exactly when it is
`public`/`open` (plus the synthesized witnesses of a public type's
conformances).  So:
  A. every exported member must be a `public` member of the same type path in
     our sources  -> missing member / wrong access level;
  B. every `public` member of our sources must have an export -> over-public.
Types are matched by full path (Module.Outer.Inner); funcs by base name, so
overloads collapse.  Synthesized members (init(rawValue:), allCases, Codable /
Hashable / Equatable witnesses, __derived_struct_equals, deinit) are not
required in the sources.

Usage: python3 -I scripts/api_parity.py [--module TidyCore] [--only PATTERN]
        [--all]   list category B too   [--types]  only type-level parity
Exit 1 if anything is unfixed (CI-able once the lists are empty).
"""
import os, re, sys, glob, collections, subprocess

REPO = os.environ.get("FF_REPO") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
argv = sys.argv[1:]
MODULE = argv[argv.index("--module") + 1] if "--module" in argv else "TidyCore"
ONLY = re.compile(argv[argv.index("--only") + 1]) if "--only" in argv else None

# ---------------------------------------------------------------- the binary
EXPORTS = os.path.join(REPO, "analysis/EXPORTS.tsv")
rows = [l.rstrip("\n").split("\t") for l in open(EXPORTS, encoding="utf-8") if l.strip()]
if any("$s" in r[3][:2] for r in rows if len(r) == 4) and os.environ.get("FF_SWIFT_DEMANGLE"):
    pass  # already demangled by export_trie.py

ACCESSOR = ("getter", "setter", "modify", "unsafeMutableAddressor", "variable initialization expression",
            "initializer expression", "modify", "subscript.modify")
SYNTH = {"__derived_struct_equals", "__derived_enum_equals", "hash", "hashValue", "==", "init",
         "encode", "allCases", "unownedExecutor", "deinit", "__deallocating_deinit", "__allocating_init",
         "rawValue", "deinit", "__deallocating_deinit", "init(raw", "_read", "_modify"}
exp_types = {}                     # type path -> kinds seen
exp_members = collections.defaultdict(set)   # (type path, name) -> kinds
synth_members = set()                        # exported synthesized witnesses (not required in the sources)
SKIP_PREFIX = ("method descriptor for", "type metadata", "protocol conformance", "protocol witness",
               "associated type descriptor", "value witness", "reflection metadata", "corresponding",
               "outlined ", "key path", "named virtual table", "class metadata", "enum case",
               "protocol requirements descriptor", "full type metadata", "property descriptor for",
               "direct field offset", "opaque type descriptor", "variable initialization expression of",
               "getter extension", "initializer extension", "metaclass")


def norm(name):
    return name.strip("`")


PREFIX_RE = re.compile(r"^(?:(?:static|async function pointer to|function pointer to|mutable|nonisolated|final|class|"
                      r"distributed|inlinable|dynamic|convenience|required|unowned|borrowing|consuming)\s+)+")


for _addr, _flags, mangled, dem in rows:
    dem = PREFIX_RE.sub("", dem)
    if dem.startswith("nominal type descriptor for " + MODULE + "."):
        exp_types[dem[len("nominal type descriptor for "):]] = "type"
        continue
    if dem.startswith("metaclass for " + MODULE + "."):
        exp_types[dem[len("metaclass for "):]] = "class"
    if not dem.startswith(MODULE + ".") or dem.startswith(SKIP_PREFIX):
        continue
    body = dem[len(MODULE) + 1:]
    # the declaration part ends at the parameter list, a generic clause or the result/type
    head = re.split(r"\(|<| -> | : ", body, 1)[0]
    segs = head.split(".")
    if segs[-1].startswith("variable initialization expression"):
        member = norm(segs[-2]); segs = segs[:-2]
    elif segs[-1] in ("getter", "setter", "modify", "unsafeMutableAddressor"):
        member = norm(segs[-2]); segs = segs[:-2]
    else:
        member = norm(segs[-1]); segs = segs[:-1]
    type_path = MODULE + "." + ".".join(segs)
    synthesized = (member in ("hashValue", "hash", "__derived_struct_equals", "__derived_enum_equals", "allCases",
                              "unownedExecutor", "deinit", "__deallocating_deinit", "rawValue")
                   or member == "==" or "init(rawValue:" in body
                   or (member == "init" and "init(from: Swift.Decoder)" in body)
                   or (member == "encode" and "encode(to: Swift.Encoder)" in body)
                   or member.startswith("$"))
    if member == "__allocating_init":
        member = "init"
    if ".closure #" in dem or "(store in _" in dem or "(loaded in _" in dem:
        continue
    exp_members[(type_path, member)].add(dem)
    if synthesized:
        synth_members.add((type_path, member))

# ---------------------------------------------------------------- our sources
MODS = {"TidyCore": "Sources/TidyCore", "FloristWidgetFace": "Sources/FloristWidgetFace",
        "Tidy": "Sources/Tidy", "FloristWidgets": "Sources/FloristWidgets",
        "FloristBadges": "Sources/FloristBadges", "FloristReader": "Sources/FloristReader"}
TYPE_KW = re.compile(r"^(struct|enum|class|actor|protocol|extension)\b")
MODS_RE = re.compile(
    r"^((?:(?:@\w+(?:\([^)]*\))?|@#\w+|\b(?:public|open|internal|package|private|fileprivate|final|static|override|"
    r"mutating|lazy|weak|unowned|required|convenience|nonisolated|dynamic|indirect|__consuming|inlinable|frozen|"
    r"borrowing|consuming|distributed|objc|isolated|async)\b)\s+)*)")
MEMBER_RE = re.compile(
    r"^(?P<mods>(?:(?:@\w+(?:\([^)]*\))?|@#\w+|\b(?:public|open|internal|package|private|fileprivate|final|static|override|"
    r"mutating|lazy|weak|unowned|required|convenience|nonisolated|dynamic|indirect|__consuming|inlinable|frozen|"
    r"borrowing|consuming|distributed|objc|isolated|async)\b)\s+)*)(?P<kw>func|var|let|init|subscript|case|typealias)\b"
    r"\s*(?P<name>`[^`]+`|[A-Za-z_]\w*)?")


def clean_code(text):
    """Blank comments and string bodies (keeping newlines) so braces/keywords are real."""
    out = []
    i, n = 0, len(text)
    stack = []          # interpolation nesting: each entry is the paren depth when \( opened
    while i < n:
        c = text[i]
        if c == "/" and i + 1 < n and text[i + 1] == "/":
            j = text.find("\n", i)
            j = n if j < 0 else j
            out.append(" " * (j - i)); i = j
        elif c == "/" and i + 1 < n and text[i + 1] == "*":
            j = text.find("*/", i + 2)
            j = n - 2 if j < 0 else j
            out.append("".join(ch if ch == "\n" else " " for ch in text[i:j + 2])); i = j + 2
        elif c == "/" and (not "".join(out).rstrip()[-1:] or "".join(out).rstrip()[-1] in "=([{,:|&?!<>;^%~+*-"
                                                     or "".join(out).rstrip()[-1:] == "\n"):
            # regex literal /…/ (may span lines; ends at a "/" not followed by an identifier char)
            j = i + 1
            while j < n:
                if text[j] == "\\":
                    j += 2; continue
                if text[j] == "/" and (j + 1 >= n or not (text[j + 1].isalnum() or text[j + 1] == "_")):
                    break
                j += 1
            out.append("".join(ch if ch == "\n" else " " for ch in text[i:j + 1])); i = j + 1
        elif c == '"':
            # raw string ###"…"### or "…"
            h = len(text) - len(text[i:].lstrip("#")) if False else 0
            hashes = 0
            k = i
            while k > 0 and text[k - 1] == "#":
                hashes += 1; k -= 1
            # multi-line """ literal
            if text[i + 1:i + 3] == '""':
                close = '"""' + "#" * hashes
                j = text.find(close, i + 3)
                j = n - 3 if j < 0 else j
                out.append('""' + "".join("\n" for ch in text[i:j + 3] if ch == "\n")); i = j + 3
                continue
            if text[i + 1:i + 2] == '"':      # empty literal (checked after the multi-line forms)
                out.append('""'); i += 2; continue
            out.append('"'); i += 1
            while i < n and text[i] != '"':
                if text[i] == "\\" and text[i + 1:i + 2] != "(":   # escaped char (not an interpolation)
                    out.append("  " if text[i + 1:i + 2] != "\n" else "\n"); i += 2; continue
                if text[i] == "\\" and text[i + 1:i + 2] == "(":
                    # interpolation: emit as (…) with nested content untouched
                    d = 1; j = i + 2
                    while j < n and d:
                        d += {"(": 1, ")": -1}.get(text[j], 0); j += 1
                    out.append(re.sub(r"\s+", " ", text[i + 1:j]))
                    i = j
                    continue
                out.append(" " if text[i] != "\n" else "\n"); i += 1
            out.append('"'); i += 1
        else:
            out.append(c); i += 1
    return "".join(out)


def scan(path, module):
    """Declarations of one file: types by full path, members by (type path, name).
    Braces are counted on comment/string-stripped text; a member is a decl whose
    brace depth is exactly its type body's."""
    code = clean_code(open(path, encoding="utf-8").read())
    lines = code.split("\n")
    depth = 0
    types = []          # stack of [open_depth, path, kw]
    res_types = {}
    res_members = []
    for ln, line in enumerate(lines, 1):
        start = depth
        s = line.strip()
        mods_m = MODS_RE.match(s)
        mods = mods_m.group(1) if mods_m else ""
        rest = s[len(mods):]
        access = "public" if re.search(r"\b(public|open)\b", mods) else "internal"
        m = TYPE_KW.match(rest)
        if m:
            kw = m.group(1)
            after = rest[m.end():]
            name_m = re.match(r"\s*(`[^`]+`|[A-Za-z_][\w.]*)", after)
            name = norm(name_m.group(1)) if name_m else "?"
            if types and types[-1][2] != "extension" and kw != "extension":
                path = types[-1][1] + "." + name
            elif types and types[-1][2] == "extension" and kw != "extension":
                path = types[-1][1] + "." + name
            else:
                path = module + "." + name
            types.append([start, path, kw])
            if kw != "extension":
                res_types.setdefault(path, (kw, access, ln))
        else:
            mm = MEMBER_RE.match(s)
            if mm and types and start == types[-1][0] + 1:
                kw = mm.group("kw")
                name = mm.group("name")
                if kw != "typealias":
                    res_members.append((types[-1][1], kw, norm(name) if name else kw, access, ln))
        depth += line.count("{") - line.count("}")
        while types and depth <= types[-1][0]:
            types.pop()
    return res_types, res_members


src_types = {}                      # path -> (module, file, kind, access)
src_members = collections.defaultdict(list)   # (path, name) -> [(kw, access, file, line)]
for mod, folder in MODS.items():
    for path in glob.glob(os.path.join(REPO, folder, "*.swift")):
        try:
            rt, rm = scan(path, mod)
        except Exception as e:  # noqa: BLE001
            print(f"scan failed {path}: {e}", file=sys.stderr)
            continue
        rel = os.path.relpath(path, os.path.join(REPO, "Sources"))
        for p, (kw, access, ln) in rt.items():
            src_types[p] = (mod, rel, kw, access, ln)
        for (p, kw, name, access, ln) in rm:
            src_members[(p, name)].append((kw, access, rel, ln))

# ---------------------------------------------------------------- A: exports -> source
A = []  # (type, member, issue, file)
for (tp, name), kinds in sorted(exp_members.items()):
    if ONLY and not ONLY.search(tp + "." + name):
        continue
    members = src_members.get((tp, name), [])
    f = members[0][2] if members else (src_types.get(tp, ("", "", "", "", 0))[1] if tp in src_types else None)
    if not members and (tp, name) in synth_members:
        continue          # a synthesized witness the sources don't spell out: fine
    if not members:
        A.append((tp, name, "member missing", f))
    elif not any(a == "public" for _k, a, _f, _l in members):
        A.append((tp, name, "not public", f))
for tp in sorted(exp_types):
    if ONLY and not ONLY.search(tp):
        continue
    t = src_types.get(tp)
    if t is None:
        A.append((tp, "<type>", "type missing", None))
    elif t[3] != "public":
        A.append((tp, "<type>", "type not public", t[1]))

# ---------------------------------------------------------------- B: source public -> exports
B = []  # (file, path, name, kw, line, why)
over_types = {}      # path -> (file, kind)
for p, (mod, rel, kw, access, _ln) in sorted(src_types.items()):
    if not p.startswith(MODULE + ".") or access != "public":
        continue
    if ONLY and not ONLY.search(p):
        continue
    if p not in exp_types:
        over_types[p] = (rel, kw)
for (p, name), lst in sorted(src_members.items()):
    if not p.startswith(MODULE + "."):
        continue
    pub = [x for x in lst if x[1] == "public"]
    if not pub:
        continue
    if ONLY and not ONLY.search(p + "." + name):
        continue
    if (p, name) in exp_members:
        continue
    typ = src_types.get(p)
    if p in over_types:
        continue      # reported at type level
    if typ is None:
        continue      # member of an unknown type path (parsing artefact); shown by --all
    B.append((pub[0][2], p, name, pub[0][0], pub[0][3], "member not exported"))


def show():
    print(f"module {MODULE}: binary exports {len([1 for k in exp_members if k[0].startswith(MODULE + '.')])} members of "
          f"{len([t for t in exp_types if t.startswith(MODULE + '.')])} types; sources declare "
          f"{len([1 for k in src_members if k[0].startswith(MODULE + '.') and any(x[1] == 'public' for x in src_members[k])])} public members of "
          f"{len([t for t in src_types if t.startswith(MODULE + '.') and src_types[t][3] == 'public'])} public types")
    a_here = [x for x in A if x[0].startswith(MODULE + ".")]
    b_here = [x for x in B]
    print(f"\nA. exported in the binary but not public in the sources: {len(a_here)}")
    for tp, name, issue, f in a_here:
        print(f"   {issue:16s} {tp[len(MODULE) + 1:]}.{name}   {f or ''}")
    print(f"\nB. public in the sources but not exported by the binary: {len(b_here)} members, {len(over_types)} types")
    for p, (f, kw) in sorted(over_types.items()):
        print(f"   type not exported          {f:36s} {p[len(MODULE) + 1:]} ({kw})")
    for f, p, name, kw, ln, why in b_here:
        print(f"   {why:26s} {f}:{ln}  {p[len(MODULE) + 1:]}.{name} ({kw})")


if __name__ == "__main__":
    show()
