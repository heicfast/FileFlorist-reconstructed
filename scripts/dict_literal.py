#!/usr/bin/env python3
"""dict_literal.py — decode a static dictionary literal that the original builds
with repeated `add #1` calls (the `var d = [:]; for (k, v) in [(…), …] { … }`
shape of RuleReader.kindWords / extensionWords and QueryReader.themeWords):
each call takes two statically emitted array storages in x0 / x1.

Usage: FF_REPO=<repo> python3 -I scripts/dict_literal.py @0xCLOSURE [--kinds bytes|strings]
   bytes   (default) x0 holds a [Enum] storage (1-byte raw values), x1 a [String] storage
   strings both hold [String] storages
Prints `x0-elements  ->  x1-elements` per call, in call order.
"""
import os, re, sys, struct
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402
from static_array import decode_array  # noqa: E402

ROOT = os.environ["FF_REPO"]
argv = sys.argv[1:]
KINDS = "strings" if "--kinds strings" in " ".join(argv) else "bytes"
fn = next(a for a in argv if a.startswith("@"))
binpath = os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist")
b = ff_fn.Bin(binpath)
b.cache = ff_fn.load_cache()

text = ff_fn.dumps_for([fn]) if hasattr(ff_fn, "dumps_for") else None
if text is None:
    import io, contextlib
    buf = io.StringIO()
    real = sys.argv
    sys.argv = ["ff_fn.py", fn]
    try:
        with contextlib.redirect_stdout(buf):
            ff_fn.main()
    finally:
        sys.argv = real
    text = buf.getvalue()

regs = {}
pairs = []
set_source = None
for line in text.splitlines():
    m = re.match(r"^(0x[0-9a-f]+): (\w+)\s+(.*?)(\s+;;.*)?$", line)
    if not m:
        continue
    mn, ops = m.group(2), (m.group(3) or "").split("  ;;")[0]
    ma = re.match(r"(x\d+), #(0x[0-9a-f]+)$", ops)
    if mn == "adrp" and ma:
        regs[ma.group(1)] = int(ma.group(2), 16)
        continue
    mm = re.match(r"(x\d+), (x\d+), #(0x[0-9a-f]+)$", ops)
    if mn == "add" and mm and mm.group(2) in regs:
        regs[mm.group(1)] = regs[mm.group(2)] + int(mm.group(3), 16)
        continue
    mv = re.match(r"(x\d+), (x\d+)$", ops)
    if mn == "mov" and mv:
        regs.pop(mv.group(1), None)
        if mv.group(2) in regs:
            regs[mv.group(1)] = regs[mv.group(2)]
        continue
    if mn == "bl" and "_nonEmptyArrayLiteral" in line:
        set_source = regs.get("x0")          # the [Enum] storage the Set literal is built from
        continue
    if mn == "bl" and "add #1" in line:
        if KINDS == "strings":
            k, v = regs.get("x0"), regs.get("x1")
        else:
            # `d[word] = kinds`: x0 = the [String] storage, x1 = the Set made just before
            k, v = set_source, regs.get("x0")
        if k and v:
            pairs.append((k, v))
        regs = {}

def off(a):
    for seg, sect, addr, size, o, flags, r1, r2 in b.sects:
        if addr and addr <= a < addr + size:
            return o + (a - addr)
    return None

def raw_bytes(a):
    o = off(a)
    cnt = struct.unpack_from("<Q", b.data, o + 16)[0]
    return list(b.data[o + 0x20:o + 0x20 + cnt])

def strings(a):
    return [v for v, _, _ in decode_array(b, a)]

for i, (k, v) in enumerate(pairs):
    left = strings(k) if KINDS == "strings" else raw_bytes(k)
    right = strings(v)
    print(f"#{i}  {left}  ->  {right}")
print(f"{len(pairs)} pairs")
