#!/usr/bin/env python3
"""stringskeleton.py — the structural skeleton of a ff_fn.py dump with every
mov/movk-built register resolved: calls, conditional selects (with the constant
each candidate register holds), stores of two resolved registers (decoded as
small strings when the pair is one), float/compare tests and branches.  For the
functions whose wording is built from many short pieces (Insights.*), this is
the reading aid between ff_small.py (single words) and the raw listing.

Usage: FF_REPO=<repo> python3 -I scripts/ff_fn.py @0xADDR [size] | python3 -I scripts/stringskeleton.py
"""
import re, sys

M = (1 << 64) - 1
w = {}


def small(a, b):
    d = b >> 56
    if (d & 0xF0) in (0xE0, 0xA0):
        n = d & 0xF
        return (a.to_bytes(8, "little") + (b & ((1 << 56) - 1)).to_bytes(7, "little"))[:n].decode("utf8", "replace")
    return None


def show(r):
    v = w.get(r)
    if v is None:
        return "?"
    return f"{v:#x}"


SKIP = ("swift_bridgeObject", "_createNewBuffer", "isUniquelyReferenced", "HasherV", "hash4into",
        "chkstk", "instantiate", "witness", "outlined destroy", "swift_release", "swift_retain")
KEEP = ("bl", "csel", "csinc", "stp", "str", "stur", "fmov", "fcmp", "fcmp", "b.eq", "b.ne", "b", "cbz", "cbnz", "tbz", "tbnz", "fcvt", "scvtf", "fadd", "fsub", "fmul", "fdiv")
for line in sys.stdin:
    line = line.rstrip("\n")
    m = re.match(r"^(0x[0-9a-f]+): (\w+)\s+(.*?)(\s+;;.*)?$", line)
    if not m:
        continue
    addr, mn, ops = m.group(1), m.group(2), (m.group(3) or "").split("  ;;")[0]
    mm = re.match(r"(x\d+), #(0x[0-9a-f]+)(?:, lsl #(\d+))?$", ops)
    if mn == "mov" and mm:
        w[mm.group(1)] = (int(mm.group(2), 16) << int(mm.group(3) or 0)) & M
    elif mn == "movk" and mm:
        w[mm.group(1)] = (w.get(mm.group(1), 0) | (int(mm.group(2), 16) << int(mm.group(3) or 0))) & M
    elif mn in ("fmov",):
        pass
    elif mn not in ("str", "stur", "stp", "cmp", "br", "blr", "cbz", "cbnz", "tbz", "tbnz", "bl"):
        # the first operand register is overwritten
        dst = re.match(r"(x\d+|w\d+)", ops)
        if dst:
            w.pop("x" + dst.group(1)[1:], None)
    if any(s in line for s in SKIP):
        continue
    if mn not in KEEP and not (mm and mn == "mov" and int(mm.group(2), 16) > 0xff):
        continue
    note = ""
    ms = re.match(r"(csel|csinc)\s+(x\d+), (x\d+), (x\d+), (\w+)", ops)
    if ms:
        _, d, a, b, cond = ms.groups()
        sa, sb = small(w.get(a, 0), w.get(b, 0)), None
        note = f"   ; {cond}: {a}={show(a)} {b}={show(b)}"
    mp = re.match(r"(stp|str)\s+(x\d+), (x\d+)?,?\s*\[(.*)\]$", ops)
    if mp and mp.group(2) and mp.group(1) in w and mp.group(2) in w:
        s = small(w[mp.group(1)], w[mp.group(2)])
        note = f"   ; pair {show(mp.group(1))} {show(mp.group(2))}" + (f" smallstr {s!r}" if s else "")
    if ";;" in line:
        note += "   " + line.split(";;")[1].strip()
    body = line.split(": ", 1)[1].split("  ;;")[0][:72]
    print(f"{addr}: {body}{note}")
