#!/usr/bin/env python3
"""rev_lit_audit.py — the reverse of lit_audit.py: every readable C string of the
ORIGINAL binary's __cstring / __oslogstring sections that no reconstructed source
literal contains, and that no bundled resource (Localizable.strings, appintents
JSON, Info.plist) carries either.

Usage: FF_REPO=<repo> python3 -I scripts/rev_lit_audit.py [--all] [--min N] [--json OUT]
  --all   include non-prose strings too (paths, formats, identifiers)
  --min N minimum length (default 16)

Each unreferenced string is one of:
  (a) a label / message / key of code we have not decoded or do not have at all
      -> a parity hole, best starting point for the next decode;
  (b) a compiler / runtime / framework string (Swift type names, reflection
      names, "unobjc_msgSend$…" selectors, OSLog formats, libc symbols).
Heuristics: prose = starts with a letter, has a space, mostly ASCII letters or
punctuation; paths / dotted identifiers / percent formats are classed 'other'.
Exit: prints the list sorted by kind; --json writes {"prose": [...], "other": [...]}.
"""
import os, re, sys, json, struct, glob, plistlib

REPO = os.environ.get("FF_REPO") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BIN = os.path.join(REPO, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist")
argv = sys.argv[1:]
SHOW_ALL = "--all" in argv
MIN = int(argv[argv.index("--min") + 1]) if "--min" in argv else 16
JSON_OUT = argv[argv.index("--json") + 1] if "--json" in argv else None


def unescape(s):
    try:
        return s.encode("utf-8").decode("unicode_escape").encode("latin1").decode("utf-8")
    except Exception:
        return s


def sections():
    d = open(BIN, "rb").read()
    ncmds = struct.unpack_from("<I", d, 16)[0]
    off = 32
    out = {}
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", d, off)
        if cmd == 0x19:
            nsects = struct.unpack_from("<I", d, off + 64)[0]
            so = off + 72
            for _s in range(nsects):
                sectname = d[so:so + 16].split(b"\0")[0].decode()
                segname = d[so + 16:so + 32].split(b"\0")[0].decode()
                addr, size, offset = struct.unpack_from("<QQI", d, so + 32)
                out[(segname, sectname)] = d[offset:offset + size]
                so += 80
        off += cmdsize
    return out


def cstrings(blob):
    for s in blob.split(b"\0"):
        if s:
            try:
                yield s.decode("utf-8")
            except UnicodeDecodeError:
                continue


secs = sections()
strings = set()
for key in (("__TEXT", "__cstring"), ("__TEXT", "__oslogstring")):
    if key in secs:
        strings.update(cstrings(secs[key]))

# every literal segment of the reconstructed sources (decoded), 4+ chars
lits = set()
for path in glob.glob(os.path.join(REPO, "Sources", "*", "*.swift")):
    body = "\n".join(l for l in open(path, encoding="utf-8").read().split("\n") if not l.strip().startswith("//"))
    for m in re.finditer(r'(#{0,2})"((?:[^"\\\n]|\\.)*)"', body):
        t = m.group(2) if m.group(1) else unescape(m.group(2))
        for seg in re.split(r"\\\([^)]*\)", t):
            if len(seg.strip().encode("utf-8")) >= 4:
                lits.add(seg)
blob_src = "\x00".join(lits).encode("utf-8")

# resource blobs
res = b""
for root in ("Resources", "analysis/original-bundle/File Florist.app/Contents/Resources"):
    for path in glob.glob(os.path.join(REPO, root, "**", "*"), recursive=True):
        if os.path.isfile(path) and os.path.getsize(path) < 4_000_000 and not path.endswith((".car", ".icns", ".mlmodelc")):
            try:
                res += open(path, "rb").read() + b"\x00"
            except Exception:
                pass


def is_prose(s):
    if len(s) < MIN or not re.match(r"[A-Za-z“‘(\[]", s):
        return False
    if " " not in s.strip():
        return False
    letters = sum(ch.isalpha() or ch.isspace() or ch in ".,;:!?’‘“”\"'()[]/·—–-%&$₹" for ch in s)
    return letters / len(s) > 0.92


prose, other = [], []
for s in sorted(strings):
    if len(s.encode("utf-8")) < MIN:
        continue
    if s.encode("utf-8") in blob_src:
        continue
    if res.find(s.encode("utf-8")) >= 0:
        continue
    (prose if is_prose(s) else other).append(s)

if JSON_OUT:
    json.dump({"prose": prose, "other": other}, open(JSON_OUT, "w"), indent=1)
print(f"cstrings scanned: {len(strings)}   unreferenced prose: {len(prose)}   other: {len(other)}")
for s in prose:
    print("PROSE ", s)
if SHOW_ALL:
    for s in other:
        print("OTHER ", s)
