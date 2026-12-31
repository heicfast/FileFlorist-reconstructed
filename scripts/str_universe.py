#!/usr/bin/env python3
"""str_universe.py — every string the original binary can hold as a literal:
  (1) __cstring / __oslogstring bytes (16+ bytes and the short ones too),
  (2) Swift small strings built in code as mov/movk register pairs and stored
      with stp/str (the 16-byte String struct: w0 = first 8 bytes, w1 = bytes
      8-14 + the count byte 0xE0+count for ASCII, 0xA0+count otherwise),
  (3) small-string structs sitting in static storage (string arrays, set
      literals) — every 16-byte-aligned pair in __const/__data/__constg_swiftt
      whose second word carries a small-string count byte and printable bytes.
Usage: FF_REPO=<repo> python3 -I scripts/str_universe.py [--out analysis/STR_UNIVERSE.json]
"""
import os, sys, json, struct
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402
import capstone  # noqa: E402

ROOT = os.environ["FF_REPO"]
out = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else os.path.join(ROOT, "analysis/STR_UNIVERSE.json")
APP = os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents")
BINS = {
    "main": os.path.join(APP, "MacOS/File Florist"),
    "reader": os.path.join(APP, "MacOS/FloristReader"),
    "widgets": os.path.join(APP, "PlugIns/FloristWidgets.appex/Contents/MacOS/FloristWidgets"),
    "badges": os.path.join(APP, "PlugIns/FloristBadges.appex/Contents/MacOS/FloristBadges"),
}
A = capstone.arm64
_X0, _W0 = A.ARM64_REG_X0, A.ARM64_REG_W0
def norm(r):
    """a wN register id -> the xN id (capstone keeps them apart; the code does not)"""
    return r - _W0 + _X0 if _W0 <= r < _W0 + 31 else r
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
md.detail = True

small = set()      # small strings (<= 15 bytes)
large = set()      # cstrings
per_bin = {}

def decode_small(w0, w1):
    top = w1 >> 56
    if 0xE0 <= top <= 0xEF:
        count = top - 0xE0
        raw = w0.to_bytes(8, "little") + (w1 & 0x00FFFFFFFFFFFFFF).to_bytes(7, "little")
        b = raw[:count]
        if all(0x20 <= c < 0x7F for c in b):
            return b.decode("ascii")
    elif 0xA0 <= top <= 0xAF:
        count = top - 0xA0
        raw = w0.to_bytes(8, "little") + (w1 & 0x00FFFFFFFFFFFFFF).to_bytes(7, "little")
        b = raw[:count]
        try:
            t = b.decode("utf8")
            if t.isprintable() or "\n" in t or "\t" in t:
                return t
        except UnicodeDecodeError:
            pass
    return None

for name, path in BINS.items():
    b = ff_fn.Bin(path)
    b.cache = ff_fn.load_cache()
    n_cs = n_code = n_static = 0
    # (1) cstrings
    for segname, sectname, addr, size, offset, flags, r1, r2 in b.sects:
        if sectname in ("__cstring", "__oslogstring"):
            o, end = offset, offset + size
            while o < end:
                e = b.data.find(b"\0", o, end)
                if e < 0:
                    break
                s = b.data[o:e]
                if len(s) >= 1:
                    try:
                        t = s.decode("utf8")
                        if t and (t.isprintable() or "\n" in t or "\t" in t):
                            large.add(t); n_cs += 1
                    except UnicodeDecodeError:
                        pass
                o = e + 1
    # (3) static small-string structs
    for segname, sectname, addr, size, offset, flags, r1, r2 in b.sects:
        if sectname not in ("__const", "__data", "__constg_swiftt"):
            continue
        o, end = offset, offset + size
        for p in range(o, end - 16, 8):
            w0, w1 = struct.unpack_from("<QQ", b.data, p)
            t = decode_small(w0, w1)
            if t:
                before = len(small)
                small.add(t)
                if len(small) != before:
                    n_static += 1
    # (2) code immediates: mov/movk build the two words of a small String right
    # before an stp stores them; any other write to a register forgets its value
    groups = ff_fn.debug_map(b)
    seen_fn = set()
    KEEP = {"cmp", "tst", "cmn", "cbz", "cbnz", "tbz", "tbnz", "stp", "str", "stur", "sturb", "sturh",
            "bl", "blr", "br", "ret"}
    for (mod, base), fns in groups.items():
        for fn in fns:
            addr, size = fn["addr"], fn["size"]
            if not addr or not size or size > 300000 or addr in seen_fn:
                continue
            seen_fn.add(addr)
            o = b.vm2off(addr)
            if o is None:
                continue
            regs = {}
            for ins in md.disasm(b.data[o:o + size], addr):
                ops = ins.operands
                m = ins.mnemonic
                if m in ("mov", "movz") and len(ops) == 2 and ops[0].type == A.ARM64_OP_REG and ops[1].type == A.ARM64_OP_IMM:
                    regs[norm(ops[0].reg)] = ops[1].imm & 0xFFFFFFFFFFFFFFFF
                    continue
                if m == "movk" and len(ops) == 2 and ops[0].type == A.ARM64_OP_REG and ops[1].type == A.ARM64_OP_IMM:
                    r = norm(ops[0].reg)
                    regs[r] = ((regs.get(r, 0) & ~(0xFFFF << ops[1].shift.value)) | ((ops[1].imm & 0xFFFFFFFFFFFFFFFF) << ops[1].shift.value)) & 0xFFFFFFFFFFFFFFFF
                    continue
                if m == "stp" and len(ops) >= 2 and ops[0].type == A.ARM64_OP_REG and ops[1].type == A.ARM64_OP_REG:
                    rs = (norm(ops[0].reg), norm(ops[1].reg))
                    if rs[0] in regs and rs[1] in regs:
                        t = decode_small(regs[rs[0]], regs[rs[1]])
                        if t:
                            before = len(small); small.add(t)
                            if len(small) != before:
                                n_code += 1
                    for r in rs:
                        regs.pop(r, None)
                    continue
                if m == "bl" or m == "blr":
                    # a small String can travel in an argument register pair
                    for a, b_ in ((A.ARM64_REG_X0, A.ARM64_REG_X1), (A.ARM64_REG_X2, A.ARM64_REG_X3),
                                  (A.ARM64_REG_X4, A.ARM64_REG_X5), (A.ARM64_REG_X6, A.ARM64_REG_X7),
                                  (A.ARM64_REG_X20, A.ARM64_REG_X21), (A.ARM64_REG_X22, A.ARM64_REG_X23),
                                  (A.ARM64_REG_X8, A.ARM64_REG_X9), (A.ARM64_REG_X10, A.ARM64_REG_X11),
                                  (A.ARM64_REG_X12, A.ARM64_REG_X13), (A.ARM64_REG_X14, A.ARM64_REG_X15),
                                  (A.ARM64_REG_X24, A.ARM64_REG_X25), (A.ARM64_REG_X26, A.ARM64_REG_X27),
                                  (A.ARM64_REG_X28, A.ARM64_REG_X1)):
                        if a in regs and b_ in regs:
                            t = decode_small(regs[a], regs[b_])
                            if t:
                                before = len(small); small.add(t)
                                if len(small) != before:
                                    n_code += 1
                    for r in list(regs):
                        if (r - capstone.arm64.ARM64_REG_X0) <= 18:
                            regs.pop(r, None)
                    continue
                if m.startswith("b"):
                    continue
                if ops and ops[0].type == A.ARM64_OP_REG and m not in ("str", "stur", "sturb", "sturh", "cmp", "tst", "cmn", "cbz", "cbnz", "tbz", "tbnz"):
                    regs.pop(norm(ops[0].reg), None)
    per_bin[name] = (n_cs, n_code, n_static)

# also: every short cstring is already in `large`; the universe is the union
universe = {"large": sorted(large), "small": sorted(small)}
with open(out, "w", encoding="utf8") as f:
    json.dump(universe, f, ensure_ascii=False, indent=0)
print(f"cstrings {len(large)}  small (code+static) {len(small)}  per-bin {per_bin}")
print(f"written {out}")
