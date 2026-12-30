#!/usr/bin/env python3
"""codegen_diff.py — compare a candidate compiled by the CI codegen probe (arm64
assembly from the macos-26 toolchain) with the original function in the binary.

Usage:
  FF_REPO=<repo> python3 -I codegen_diff.py CAND.s 'CAND_SYMBOL_REGEX' 0xORIG_ADDR

Prints the two instruction streams as aligned "signature" lines: every call with
its target (demangled for the original, symbol for the candidate), every
compare/move/fmov immediate, and the branch skeleton.  Register numbers, stack
offsets and block labels are dropped; `bl` targets are reduced to their last
identifier so `_$sS2SSysWl` and `_$sSS2SSysWl` compare equal.
"""
import os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("FF_REPO") or os.path.dirname(HERE)
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402

KEEP = re.compile(r"^\s*(bl|blr|b\.eq|b\.ne|b\.hs|b\.hi|b\.lo|b\.ls|b\.gt|b\.lt|b\.ge|b\.le|b\.mi|b\.pl|tbz|tbnz|cbz|cbnz|brk|ret|cmp|cmn|tst|fmov|movk|mov|movi|ldr|adrp|add|sub|and|orr|csel|cset|csinc|dup|cmhi|cmeq|umaxv|uminv|smaxv|uminv)\b")
IMM = re.compile(r"#?-?0x[0-9a-fA-F]+|#[0-9]+")
SKIP_OPS = re.compile(r"^\s*(ldr|adrp|add)\s+x\d+,\s*\[?x\d+.*(?:GOT|@PAGE|lCPI|l_.str|Lsection|_\$s8kd|_\$s8tidy|_\$s7kd|__swift|_swift|_\$s8)")


def canon_target(t):
    t = t.strip()
    t = re.sub(r"@PAGE\+\d+|@PAGEOFF\+\d+|@PLT|@GOTPAGE|@GOTPAGEOFF", "", t)
    t = t.rstrip("L:_")
    return t


def sig_line(op, rest):
    imms = IMM.findall(rest)
    return op, [i.lower().replace("0x", "0x") for i in imms]


def from_candidate(asm_path, sym_regex):
    text = open(asm_path, encoding="utf-8", errors="replace").read().split("\n")
    pat = re.compile(sym_regex)
    out, inside = [], False
    for ln in text:
        if not inside:
            if re.match(r"^\$?[A-Za-z_][A-Za-z0-9_$]*:\s*;\s*@", ln) and pat.search(ln.split(":")[0]):
                inside = True
            continue
        if "; -- End function" in ln:
            break
        m = re.match(r"^\t([a-z0-9.]+)\s*(.*)$", ln)
        if not m:
            continue
        op, rest = m.group(1), m.group(2)
        if op.startswith(".cfi") or op.startswith(".loc") or op in (".long", ".quad"):
            continue
        if op in ("bl", "blr"):
            out.append(("call", canon_target(rest.split(";")[0])))
        elif op.startswith("b") or op in ("tbz", "tbnz", "cbz", "cbnz", "brk", "ret"):
            out.append(("br", op))
        elif op in ("cmp", "cmn", "tst", "fmov", "movk", "movi", "dup", "cmhi", "cmeq", "umaxv", "smaxv", "uminv", "uminv") or (op in ("mov", "csel", "cset", "csinc") and IMM.search(rest.split(";")[0])):
            op2, imms = sig_line(op, rest.split(";")[0])
            out.append((op2, " ".join(imms)))
    return out


def from_original(addr):
    b = ff_fn.Bin(ff_fn.BIN_DEFAULT)
    b.cache = ff_fn.load_cache()
    fn = None
    for (mod, base), lst in ff_fn.debug_map(b).items():
        for f in lst:
            if f["stab"] == "FUN" and f["addr"] == addr:
                fn = f
                break
    if fn is None:
        raise SystemExit(f"no debug-map function at 0x{addr:x}")
    dump = ff_fn.dump(b, fn["addr"], fn["size"])
    out = []
    for ln in dump.split("\n"):
        m = re.match(r"^0x[0-9a-f]+: (\S+)\s+(.*)$", ln)
        if not m:
            continue
        op, rest = m.group(1), m.group(2)
        if op in ("bl", "blr"):
            tgt = re.search(r"-> (.*)$", rest)
            out.append(("call", canon_target(tgt.group(1) if tgt else rest)))
        elif op.startswith("b") or op in ("tbz", "tbnz", "cbz", "cbnz", "brk", "ret"):
            out.append(("br", op))
        elif op in ("cmp", "cmn", "tst", "fmov", "movk", "movi", "dup", "cmhi", "cmeq", "umaxv", "smaxv", "uminv", "uminv") or (op in ("mov", "csel", "cset", "csinc") and IMM.search(rest.split(";;")[0])):
            op2, imms = sig_line(op, rest.split(";;")[0])
            if imms:
                out.append((op2, " ".join(imms)))
    return out, fn["name"], fn["size"]


def main():
    asm, sym, addr = sys.argv[1], sys.argv[2], int(sys.argv[3], 0)
    cand = from_candidate(asm, sym)
    orig, name, size = from_original(addr)
    print(f"original 0x{addr:x} (+0x{size:x}): {name[:160]}")
    print(f"{'ORIGINAL':70s} | CANDIDATE ({os.path.basename(asm)})")
    calls_o = [x for x in orig if x[0] == "call"]
    calls_c = [x for x in cand if x[0] == "call"]
    i = j = 0
    same_calls = calls_o == calls_c
    print(f"call sequences equal: {same_calls}   ({len(calls_o)} vs {len(calls_c)} calls)")
    for k in range(max(len(orig), len(cand))):
        a = (orig[k][0] + " " + str(orig[k][1])) if k < len(orig) else ""
        c = (cand[k][0] + " " + str(cand[k][1])) if k < len(cand) else ""
        flag = " " if a.split(" ")[0:1] == c.split(" ")[0:1] else "!"
        print(f"{flag} {a[:68]:68s} | {c[:68]}")


if __name__ == "__main__":
    main()
