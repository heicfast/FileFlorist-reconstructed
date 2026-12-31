#!/usr/bin/env python3
"""lit_full.py — every string literal in the reconstructed sources (any length)
checked against the original's complete string universe (analysis/STR_UNIVERSE.json,
built by str_universe.py: cstrings + small strings in code and static storage).
Reports, per file, the literals whose bytes occur nowhere in the original — the
candidates for invented wording. Literals under 2 bytes and pure punctuation
are skipped (unverifiable noise); a literal that is a segment of a multi-line
or interpolated literal is judged on its own.

Usage: FF_REPO=<repo> python3 -I scripts/lit_full.py [path-prefix] [--list]
"""
import os, re, sys, json, warnings
warnings.filterwarnings("ignore", message="invalid escape sequence")
REPO = os.environ["FF_REPO"]
U = json.load(open(os.path.join(REPO, "analysis/STR_UNIVERSE.json"), encoding="utf8"))
SMALL = set(U["small"]); LARGE = set(U["large"])
LARGE_BLOB = "\x00" + "\x00".join(LARGE) + "\x00"
args = sys.argv[1:]
prefix = next((a for a in args if not a.startswith("--")), "")
LIST = "--list" in args

def unescape(s):
    # Swift's \u{XXXX} spellings become the characters themselves before the
    # generic escape pass (which does not know them)
    s = re.sub(r"\\u\{([0-9A-Fa-f]{1,8})\}", lambda m: chr(int(m.group(1), 16)), s)
    try:
        return s.encode("utf-8").decode("unicode_escape").encode("latin1").decode("utf-8")
    except Exception:
        return s

def present(t):
    if t in SMALL or t in LARGE:
        return True
    if ("\x00" + t + "\x00") in LARGE_BLOB:   # a whole cstring boundary match (same as above, cheap)
        return True
    return False

total = invented = 0
rows = []
for mod in sorted(os.listdir(os.path.join(REPO, "Sources"))):
    d = os.path.join(REPO, "Sources", mod)
    for fn in sorted(os.listdir(d)):
        if not fn.endswith(".swift"):
            continue
        path = os.path.join(d, fn)
        rel = os.path.join("Sources", mod, fn)
        if prefix and prefix not in rel:
            continue
        lines = [l for l in open(path, encoding="utf-8").read().split("\n") if not l.strip().startswith("//")]
        body = "\n".join(lines)
        lits = []
        # single-line literals, raw or not
        for m in re.finditer(r'(#{0,2})"((?:[^"\\\n]|\\.)*)"', body):
            raw, b = m.group(1), m.group(2)
            lits.append(b if raw else unescape(b))
        # multi-line
        for m in re.finditer(r'(#{0,2})"""((?:[^\\]|\\.)*?)"""', body, re.S):
            b = m.group(2)
            if b.startswith("\n"):
                b = b[1:]
            ls = b.split("\n")
            if ls and not ls[-1].strip():
                indent = ls[-1]
                b = "\n".join(ln[len(indent):] if ln.startswith(indent) else ln.lstrip() for ln in ls[:-1]) + "\n"
            lits.append(b if m.group(1) else unescape(b))
        bad = []
        n = 0
        for l in lits:
            # interpolation segments
            segs = [s for s in re.split(r"(?<!\\)\\\(.*?\)", l) if s]
            for s in segs:
                n += 1
                if len(s) < 2 or not re.search(r"[A-Za-z\u0080-\uffff]", s):
                    continue
                if not present(s):
                    bad.append(s)
        total += n; invented += len(bad)
        rows.append((len(bad), n, rel, sorted(set(bad))))

rows.sort(key=lambda r: -r[0])
print(f"# literals judged {total}; not found in the original {invented}")
for nb, n, rel, bad in rows:
    if nb == 0:
        continue
    print(f"{nb:5d}/{n:<5d} {rel}")
    if LIST:
        for s in bad:
            print(f"          {s[:150]!r}")
