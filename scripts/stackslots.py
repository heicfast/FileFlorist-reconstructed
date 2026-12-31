#!/usr/bin/env python3
"""stackslots.py — rewrite a ff_fn.py disassembly so every stack operand gets a
stable name relative to the frame pointer.

The Swift arm64 backend addresses locals as `sub xN, x29, #A` … `[xN, #B]`; a
linear pass (in address order) remembers A per register and prints
`[x29-#0x(A+B)]` next to the operand, so the same local keeps one name across
the function. Small strings built by mov/movk are decoded inline too.

Usage: FF_REPO=<repo> python3 -I scripts/stackslots.py @0xFNADDR > out.txt
"""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402

argv = sys.argv[1:]
if argv and argv[0] == "-":
    text = sys.stdin.read()
else:
    import io, contextlib
    buf = io.StringIO()
    real_argv = sys.argv
    sys.argv = ["ff_fn.py"] + argv
    try:
        with contextlib.redirect_stdout(buf):
            ff_fn.main()
    finally:
        sys.argv = real_argv
    text = buf.getvalue()

frames = {}
words = {}   # reg -> 64-bit value built by mov/movk


def small(w0, w1):
    n = (w1 >> 56) - 0xE0
    if 0 <= n <= 15:
        raw = w0.to_bytes(8, "little") + (w1 & ((1 << 56) - 1)).to_bytes(7, "little")
        try:
            return raw[:n].decode("utf8")
        except UnicodeDecodeError:
            return None
    return None


out = []
for line in text.splitlines():
    m = re.match(r"^(0x[0-9a-f]+): (\w+)\s+(.*?)(\s+;;.*)?$", line)
    notes = []
    if m:
        addr, mn, ops, cmt = m.group(1), m.group(2), m.group(3), m.group(4) or ""
        ops_clean = ops.split("  ;;")[0]
        # frame base tracking
        mm = re.match(r"(x\d+|sp), x29, #(0x[0-9a-f]+|\d+)", ops_clean)
        if mn == "sub" and mm:
            frames[mm.group(1)] = int(mm.group(2), 0)
        mm2 = re.match(r"(x\d+), sp$", ops_clean)
        if mn == "mov" and mm2 and mm2.group(1) in frames:
            del frames[mm2.group(1)]
        # stack operands
        mo = re.search(r"\[(x\d+|sp)(?:, #(-?0x[0-9a-f]+|-?\d+))?\]", ops_clean)
        if mo and mo.group(1) in frames:
            off = int(mo.group(2), 0) if mo.group(2) else 0
            notes.append(f"[x29-#0x{frames[mo.group(1)] - off:x}]")
        # small strings
        mm3 = re.match(r"(x\d+), #(0x[0-9a-f]+)$", ops_clean)
        if mn == "mov" and mm3:
            words[mm3.group(1)] = int(mm3.group(2), 16)
        else:
            mm4 = re.match(r"(x\d+), #(0x[0-9a-f]+), lsl #(\d+)$", ops_clean)
            if mn == "movk" and mm4:
                r = mm4.group(1)
                words[r] = words.get(r, 0) | (int(mm4.group(2), 16) << int(mm4.group(3)))
            elif mn in ("mov", "movk"):
                pass
        if mn in ("stp", "stur", "str", "mov") and "x29" not in ops_clean:
            regs = re.findall(r"\bx(\d+)\b", ops_clean)
            for r in regs:
                pass
        # print small string when both words known for a stp of two registers
        mp = re.match(r"stp\s+(x\d+), (x\d+), \[", ops_clean)
        if mp and mp.group(1) in words and mp.group(2) in words:
            s = small(words[mp.group(1)], words[mp.group(2)])
            if s is not None:
                notes.append(f"smallstr {s!r}")
        mm5 = re.match(r"(?:mov|cmp|cmn)\s+x\d+, (x\d+)$", ops_clean)
        # constants moved into place: show value
        for r in re.findall(r"\bx\d+\b", ops_clean):
            if r in words and r not in frames and mn not in ("mov", "movk") and ("x29" not in ops_clean or r != "x29"):
                pass
    if notes:
        line = line + "   ; " + " ".join(notes)
    out.append(line)
print("\n".join(out))
