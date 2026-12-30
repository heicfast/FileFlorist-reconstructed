#!/usr/bin/env python3
"""Audit Swift string literals of the reconstructed sources against the original binary.
Usage: FF_REPO=<repo> python3 -I lit_audit.py [path-prefix]
Counts, per file, the string literals (outside comments) of 16+ bytes whose bytes
do not occur anywhere in the original Mach-O -- real ones live in __cstring.
Literals under 16 bytes are Swift small strings, inlined as immediates, and are
skipped as unverifiable by byte search; interpolated literals are judged by
their 16+-byte literal segments."""
import re, sys, os, glob, warnings

# the unicode_escape codec warns on the interpolation backslashes of Swift literals
warnings.filterwarnings("ignore", message="invalid escape sequence")

REPO = os.environ["FF_REPO"]
APP = os.path.join(REPO, "analysis/original-bundle/File Florist.app/Contents")
# Each module is audited against the Mach-O binaries it is linked into:
# Tidy / TidyCore / FloristWidgetFace reach the main executable (the widget
# face also reaches the widgets appex), FloristWidgets is the appex, and
# FloristBadges / FloristReader are their own executables. (Auditing every
# module against the main binary alone reported the widgets' own strings —
# 'file-florist://open', its two descriptions — as inventions.)
BINS = {
    "main": os.path.join(APP, "MacOS/File Florist"),
    "reader": os.path.join(APP, "MacOS/FloristReader"),
    "widgets": os.path.join(APP, "PlugIns/FloristWidgets.appex/Contents/MacOS/FloristWidgets"),
    "badges": os.path.join(APP, "PlugIns/FloristBadges.appex/Contents/MacOS/FloristBadges"),
}
_DATA = {k: open(v, "rb").read() for k, v in BINS.items()}
SEARCH = {
    "Tidy": ["main", "reader", "widgets", "badges"],
    "TidyCore": ["main", "reader", "widgets", "badges"],
    "FloristWidgetFace": ["main", "widgets"],
    "FloristWidgets": ["widgets", "main"],
    "FloristBadges": ["badges"],
    "FloristReader": ["reader", "main"],
}
prefix = sys.argv[1] if len(sys.argv) > 1 else ""


def present(text, module):
    b = text.encode("utf-8")
    return any(b in _DATA[k] for k in SEARCH.get(module, list(BINS)))


def unescape(s):
    try:
        return s.encode("utf-8").decode("unicode_escape", "strict").encode("latin1").decode("utf-8")
    except Exception:
        return s


rows = []
for path in sorted(glob.glob(os.path.join(REPO, "Sources", "*", "*.swift"))):
    rel = os.path.relpath(path, REPO)
    if prefix and not rel.startswith(prefix):
        continue
    lines = [l for l in open(path, encoding="utf-8").read().split("\n") if not l.strip().startswith("//")]
    body = "\n".join(lines)
    # raw strings (#"…"#) keep their escapes verbatim; ordinary ones unescape
    lits = set((m.group(1), m.group(2)) for m in re.finditer(r'(#{0,2})"((?:[^"\\\n]|\\.)*)"', body))
    total = 0
    missing = []
    for raw, l in lits:
        t = l if raw else unescape(l)
        module = os.path.relpath(path, os.path.join(REPO, "Sources")).split(os.sep)[0]
        if "\\(" in t:  # interpolated: judge by its long literal segments
            segs = [s for s in re.split(r"\\\([^)]*\)", t) if len(s.strip().encode("utf-8")) >= 16]
            total += 1
            if segs and not any(present(s, module) for s in segs):
                missing.append(t)
        else:
            if len(t.encode("utf-8")) < 16:
                continue
            total += 1
            if not present(t, module):
                missing.append(t)
    if total:
        rows.append((len(missing) / total, len(missing), total, rel, missing))
rows.sort(reverse=True)
for frac, m, t, rel, missing in rows:
    print(f"{m:3d}/{t:3d}  {frac:5.0%}  {rel}")
    for s in (missing if os.environ.get("LIT_ALL") else missing[:6]):
        print("            ", repr(s)[:int(os.environ.get("LIT_WIDTH", 70))])
