#!/usr/bin/env python3
"""static_set.py — the contents of every `static let …: Set<String> = [ … ]` in the original.

Usage: FF_REPO=<repo> python3 -I static_set.py NAME_REGEX [--file FILE_REGEX]

A set literal initialiser (`one-time initialization function for <name>`) calls
`_SetStorage.allocate(capacity: N)` with N = the literal's element count, then
walks a statically emitted [String] storage (an adrp/add pair whose register is
used as `add xN, xBase, xIndex, lsl #4`, the elements starting 0x20 past the
storage header) and inserts each element.  This script finds N and the base in
the ff_fn dump of each initialiser and decodes the storage with
static_array.decode_array, so the source-order contents come out verbatim.
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("FF_REPO") or os.path.dirname(HERE)
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402
from static_array import decode_array, swift_literal  # noqa: E402


def initialisers(pattern, file_pattern=None):
    env = dict(os.environ, FF_REPO=ROOT)
    out = subprocess.run([sys.executable, "-I", os.path.join(HERE, "ff_fn.py"), pattern],
                         capture_output=True, text=True, env=env).stdout
    chunks = re.split(r"(?m)^== ", out)
    for ch in chunks:
        if not ch.strip():
            continue
        head = ch.split("\n", 1)[0]
        name = ch.split("\n")[1].strip()
        if file_pattern and not re.search(file_pattern, head):
            continue
        yield head, name, ch.split("\n")[2:]


def decode_set_initializer(body, b):
    """(values, capacity, storage) for one initialiser's dump body, or (None, cap, base)."""
    cap = base = None
    for k, line in enumerate(body):
        mm = re.match(r"0x[0-9a-f]+: mov\s+w0, #(0x[0-9a-f]+)$", line)
        if mm and k + 1 < len(body) and "_SetStorageC8allocate8capacity" in body[k + 1]:
            cap = int(mm.group(1), 16)
        ma = re.match(r"0x[0-9a-f]+: adrp\s+(x\d+), #(0x[0-9a-f]+)(?:\s*;.*)?$", line)
        if ma:
            reg, page = ma.group(1), int(ma.group(2), 16)
            mb = re.match(r"0x[0-9a-f]+: add\s+" + reg + r", " + reg + r", #(0x[0-9a-f]+)(?:\s*;.*)?$", body[k + 1]) if k + 1 < len(body) else None
            if mb and any(re.search(r"add\s+x\d+, " + reg + r", x\d+, lsl #4", x) for x in body):
                base = page + int(mb.group(1), 16)
    if base is None:
        return None, cap, base
    rows = decode_array(b, base, cap)
    if cap is not None and len(rows) == cap and rows[0][0][1] == "?":
        rows = decode_array(b, base, None)
    return [v for (v, kind), _, _ in rows], cap, base


def main():
    pat = sys.argv[1] if len(sys.argv) > 1 else r"one-time initialization function for "
    fp = None
    if "--file" in sys.argv:
        fp = sys.argv[sys.argv.index("--file") + 1]
    b = ff_fn.Bin()
    for head, name, body in initialisers(pat, fp):
        m = re.search(r"one-time initialization function for (.+)$", name)
        if not m:
            continue
        var = m.group(1)
        values, cap, base = decode_set_initializer(body, b)
        if values is None:
            print(f"{var}: capacity={cap} base={hex(base) if base else None} (not a plain array walk)")
            continue
        print(f"{var}  ({head.split()[1]}, capacity {cap}, storage {base:#x}, {len(values)} elements)")
        print("    " + swift_literal([(v, "small") for v in values]))


if __name__ == "__main__":
    main()
