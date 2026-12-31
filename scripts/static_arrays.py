#!/usr/bin/env python3
"""static_arrays.py — every static string array a function's code takes the
address of (the `__StaticArrayStorage` objects behind set/array literals), each
dumped as its element list, in address order. Reads the 4-word header and the
16-byte String slots the way const_array.py does.
Usage: FF_REPO=<repo> python3 -I scripts/static_arrays.py @0xFNADDR [more @0x...]
"""
import os, sys, struct
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402
import capstone  # noqa: E402

ROOT = os.environ["FF_REPO"]
b = ff_fn.Bin(os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"))
b.cache = ff_fn.load_cache()
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
md.detail = True
A = capstone.arm64


def read_string(addr):
    o = b.vm2off(addr)
    if o is None:
        return None
    w0, w1 = struct.unpack_from("<QQ", b.data, o)
    top = w1 >> 56
    if 0xE0 <= top <= 0xEF or 0xA0 <= top <= 0xAF:
        count = top - (0xE0 if top >= 0xE0 else 0xA0)
        raw = w0.to_bytes(8, "little") + (w1 & 0x00FFFFFFFFFFFFFF).to_bytes(7, "little")
        try:
            return raw[:count].decode("utf8")
        except UnicodeDecodeError:
            return None
    ptr = w1 & 0x7FFFFFFFFFFF
    if ptr < 0x100000000:
        return None
    po = b.vm2off(ptr - 0x20)
    if po is None:
        return None
    e = b.data.find(b"\0", po)
    if e < 0 or e - po > 5000:
        return None
    try:
        return b.data[po:e].decode("utf8")
    except UnicodeDecodeError:
        return None


def dump_array(addr):
    o = b.vm2off(addr)
    if o is None:
        return None
    w0, w1, count, cap = struct.unpack_from("<QQQQ", b.data, o)
    if count > 5000 or (cap >> 1) != count or w0 & 0xFFFFFFFF != 2:
        return None
    items = []
    for i in range(count):
        items.append(read_string(addr + 0x20 + 16 * i))
    return items


for arg in sys.argv[1:]:
    if not arg.startswith("@"):
        continue
    fa = int(arg[1:], 0)
    o = b.vm2off(fa)
    pages = {}
    seen = []
    for ins in md.disasm(b.data[o:o + 0x4000], fa):
        ops = ins.operands
        if ins.mnemonic == "b" or ins.mnemonic == "ret":
            if ins.mnemonic == "ret" and len(seen) > 0:
                pass
        if ins.mnemonic == "adrp" and len(ops) == 2:
            pages[ops[0].reg] = ops[1].imm
        elif ins.mnemonic == "add" and len(ops) == 3 and ops[1].type == A.ARM64_OP_REG and ops[2].type == A.ARM64_OP_IMM and ops[1].reg in pages:
            t = pages[ops[1].reg] + ops[2].imm
            items = dump_array(t)
            if items is not None and t not in [s[0] for s in seen]:
                seen.append((t, items))
    print(f"== function 0x{fa:x}: {len(seen)} static string array(s)")
    for t, items in seen:
        print(f"   0x{t:x} ({len(items)}): " + " ".join(repr(x) for x in items))
