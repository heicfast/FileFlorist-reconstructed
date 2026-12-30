#!/usr/bin/env python3
"""guides_extract.py — the exact @Guide(description:) text of every @Generable type.

The @Generable macro emits `static var generationSchema: GenerationSchema`, which
builds one `GenerationSchema.Property(name:description:type:guides:)` per stored
property, in declaration order.  This script reads those getters in the original
binary (through ff_fn's annotated dump) and prints, per type and per property,
the property name (a Swift small string assembled with mov/movk, or a literal)
and its description (a __cstring literal, or nil when the property carries no
@Guide).  Short descriptions (< 16 bytes) are small strings too and are decoded
the same way.

Usage: FF_REPO=<repo> python3 -I guides_extract.py [TYPE_REGEX]
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("FF_REPO") or os.path.dirname(HERE)


def small_string(parts):
    """parts: list of 64-bit immediates for x0.. in order (the first word), plus the count word."""
    raw = b"".join(struct_pack(p) for p in parts[:-1])
    return raw.decode("utf-8", "replace").rstrip("\x00")


def struct_pack(v):
    return (v & 0xFFFFFFFFFFFFFFFF).to_bytes(8, "little")


def small(first, second):
    """Decode a Swift small string: `first` = bytes 0-7, `second` = bytes 8-13 + the 0xE0|count byte."""
    n = (second >> 56) & 0xF
    raw = struct_pack(first) + struct_pack(second & 0x00FFFFFFFFFFFFFF)
    return raw[:n].decode("utf-8", "replace")


def imm_val(tok):
    v = int(tok[1:], 16)
    return v - (1 << 64) if v >> 63 else v


def decode_getter(asm):
    """Walk the dump of one generationSchema.getter; yield (name, description) per Property.init.

    Register facts (AIPicture/AIDocument getters): a property's name is a small
    string in w0 (mov/movk) with its count word in x1; its description is a
    __cstring literal loaded with adrp/add into some register, moved with
    `sub xN, xM, #0x20` (the shared-literal encoding) and passed as `orr x3,
    xN, #0x8000…`; a property without @Guide passes x3 = 0.
    """
    imm = {}   # reg -> latest mov/movk immediate
    lit = {}   # reg -> literal text from an adrp/add pair (ff_fn annotates it after ";; ")
    out = []
    for line in asm:
        m = re.match(r"0x([0-9a-f]+): (\w+)\s+([^;]+)", line)
        if not m:
            continue
        op, rest = m.group(2), m.group(3).strip()
        dst = rest.split(",")[0].strip()
        dst = "x" + dst[1:] if dst.startswith("w") else dst
        if ";; \"" in line:                       # adrp/add naming a literal
            lit[dst] = line.split(";; ", 1)[1].strip()
            imm.pop(dst, None)
            continue
        mm = re.match(r"[xw]\d+, (#[^,]+)$", rest)
        mk = re.match(r"[xw]\d+, (#[^,]+), lsl #(\d+)$", rest)
        if op == "mov" and mm:
            imm[dst] = imm_val(mm.group(1)); lit.pop(dst, None)
        elif op == "movk" and mk and dst in imm:
            sh = int(mk.group(2)); imm[dst] = (imm[dst] & ~(0xFFFF << sh)) | (imm_val(mk.group(1)) << sh)
        elif op in ("sub", "add") and re.match(r"[xw]\d+, [xw]\d+, #", rest):
            src = rest.split(",")[1].strip()
            src = "x" + src[1:] if src.startswith("w") else src
            if src in lit and op == "sub":
                lit[dst] = lit[src]          # start-32 encoding
            else:
                lit.pop(dst, None); imm.pop(dst, None)
        elif op == "orr" and dst == "x3":
            src = rest.split(",")[1].strip()
            imm["x3"] = None
            imm["x3_src"] = "x" + src[1:] if src.startswith("w") else src
        elif op == "bl" and "GenerationSchemaV8PropertyV4name11description" in line:
            name = lit.get("x0")
            if name is None and isinstance(imm.get("x0"), int) and isinstance(imm.get("x1"), int):
                name = small(imm["x0"], imm["x1"])
            desc = None
            if imm.get("x3") is None:
                desc = lit.get(imm.get("x3_src"))
            elif isinstance(imm.get("x3"), int) and imm.get("x3") and isinstance(imm.get("x2"), int):
                desc = small(imm["x3"], imm["x2"])
            out.append((name, desc))
            imm["x3"] = None
    return out


def main():
    pat = sys.argv[1] if len(sys.argv) > 1 else r"generationSchema\.getter"
    env = dict(os.environ, FF_REPO=ROOT)
    lst = subprocess.run([sys.executable, "-I", os.path.join(HERE, "ff_fn.py"), pat],
                         capture_output=True, text=True, env=env).stdout
    chunks = re.split(r"(?m)^== ", lst)
    for ch in chunks:
        if not ch.strip():
            continue
        head, name = ch.split("\n", 1)[0], ch.split("\n")[1].strip()
        if "protocol witness" in name:
            continue
        typ = re.search(r"static (TidyCore\.[A-Za-z0-9_]+)\.generationSchema", name)
        if not typ:
            continue
        pairs = decode_getter(ch.split("\n")[2:])
        lit_clean = lambda t: t.strip('"') if isinstance(t, str) else t
        pairs = [(n, lit_clean(d)) for n, d in pairs]
        print(f"{typ.group(1)}  ({len(pairs)} properties)")
        for n, dsc in pairs:
            print(f"    {n!r:22} {dsc!r}")


if __name__ == "__main__":
    main()
