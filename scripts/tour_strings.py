#!/usr/bin/env python3
"""Dump all strings in __cstring with addresses, filtered to tour-flow keywords."""
import struct

BIN = "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"
data = open(BIN, "rb").read()
ncmds = struct.unpack_from("<I", data, 16)[0]
off = 32
sections = []
for _ in range(ncmds):
    cmd, cmdsize = struct.unpack_from("<II", data, off)
    if cmd == 0x19:  # LC_SEGMENT_64
        segname = data[off+8:off+24].split(b"\0")[0].decode()
        nsects = struct.unpack_from("<I", data, off+64)[0]
        for s in range(nsects):
            so = off + 72 + s*80
            sect = data[so:so+16].split(b"\0")[0].decode()
            addr, size, offset = struct.unpack_from("<QQI", data, so+32)
            if segname == "__TEXT" and sect in ("__cstring", "__const"):
                sections.append((sect, addr, size, offset))
    off += cmdsize

strings = []
for sect, addr, size, offset in sections:
    if sect != "__cstring":
        continue
    blob = data[offset:offset+size]
    pos = 0
    while pos < len(blob):
        end = blob.find(b"\0", pos)
        if end < 0:
            break
        s = blob[pos:end]
        try:
            t = s.decode("utf-8")
        except Exception:
            t = s.decode("latin-1")
        if len(t) > 3:
            strings.append((addr + pos, t))
        pos = end + 1

NEEDLES = [
    "lesson", "practice", "one-minute", "pond", "notch says", "receipt",
    "scanned lease", "duplicate", "invoice (3)", "auto-sort",
    "apple intelligence reads", "right-click files", "under help",
    "as you chose", "ticks itself", "paste the licence", "unlock at the foot",
    "bills due", "what your files", "what's useful", "smarter names",
    "nothing moves until", "everything can be taken", "files land in",
    "see what changes", "or let it run", "rename from finder",
    "rename with file", "each file is read", "each card is a folder",
    "happy with the plan", "changed your mind", "every file goes",
    "folders they'll go", "folder of ten", "this lesson", "tour",
    "it's on,", "watch them being", "open a card", "turn on auto",
    "turn on apple", "turn on rename", "keep it and finish",
    "remove practice", "watch the receipt", "search for something",
    "wants it again", "make practice", "florist did", "old name",
    "new name", "downloads and screenshots", "model is downloading",
    "ready for your own", "choose unlock at the", "watch:", "koi", "flower",
    "garden", "shop", "tutor",
]

seen = set()
hits = []
for a, t in strings:
    tl = t.lower()
    for k in NEEDLES:
        if k in tl:
            if (a, t) not in seen:
                seen.add((a, t))
                hits.append((a, t))
            break

for a, t in sorted(hits):
    print(f"0x{a:x}  {t!r}")
print(f"\n== {len(hits)} tour strings found ==")
