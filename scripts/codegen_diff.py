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


DEMANGLE = os.path.join(os.environ.get("SWIFTBIN", "/tmp/tc/usr/bin"), "swift-demangle")


def demangle_cands(names):
    """Demangle the candidate's `_$s` symbols in one swift-demangle run (the
    original side is already demangled).  Falls back to the mangled name."""
    todo = sorted(set(n for n in names if n.startswith("_$s")))
    out = {}
    if not todo:
        return out
    try:
        import subprocess
        r = subprocess.run([DEMANGLE], input="\n".join(todo) + "\n", capture_output=True, text=True, timeout=60)
        for m, d in zip(todo, r.stdout.split("\n")):
            out[m] = d.strip()
    except Exception:
        pass
    return out


IDENT = re.compile(r"(generic|function signature|merged function signature) (specialization|outlined) ")
CLOSURE = re.compile(r"\(closure #\d+.*")


def norm_call(name, dem):
    """A comparison key for a call target: runtime symbols keep their last
    identifier; Swift functions are reduced to `kind` + innermost name so that
    the candidate's own names (KD5.s1, kd_ldate.KD3.a) and the original's
    (KnownDocuments.station) compare equal for the same specializations."""
    name = name.replace(" [stub]", "").strip()
    if name.startswith("_$s"):
        name = dem.get(name, dem.get(name + " [stub]", name))
    name = re.sub(r"\bmerged ", "", name)
    name = re.sub(r"\bSwift\.", "", name)
    name = name.replace("(extension in Swift):", "")
    # chain of specializations: keep every <...> head, replace the innermost
    # (possibly nested) callee by its last two identifiers, or "closure"
    heads = re.findall(r"(?:(?:generic|function signature) specialization <[^>]*(?:<[^>]*>[^>]*)*>) of ", name)
    if heads:
        inner = name
        for h in heads:
            inner = inner.replace(h, "", 1)
        inner = re.sub(r"^(?:implicit |partial |outlined |merged )+", "", inner)
        inner = re.sub(r"^(?:static |class )?(?:[A-Za-z_][A-Za-z0-9_]*\.)+", "", inner, count=1)
        if CLOSURE.search(inner):
            kind = "closure"
        else:
            m = re.match(r"^(?:outlined \w+(?: \w+)*|(?:[A-Za-z_][A-Za-z0-9_]*\.)?[A-Za-z_][A-Za-z0-9_]*)(?=<|\()", inner)
            kind = m.group(0) if m else inner[:40]
        return " ".join(h.rstrip(" of ") for h in heads) + " of " + kind
    name = re.sub(r"^(?:static |class )?(?:[A-Za-z_][A-Za-z0-9_]*\.)+", "", name, count=1)
    name = name.split(" -> ")[0]
    if CLOSURE.search(name):
        return "closure"
    return name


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
    dem = demangle_cands([x[1] for x in cand if x[0] == "call"] + [x[1] for x in orig if x[0] == "call"])

    def is_bl(x):
        return x[1].startswith(("x", "via GOT")) or x[1] == "blr"

    calls_o = [norm_call(x[1], dem) for x in orig if x[0] == "call" and not is_bl(x)]
    calls_c = [norm_call(x[1], dem) for x in cand if x[0] == "call" and not is_bl(x)]
    same_calls = calls_o == calls_c
    print(f"call sequences equal: {same_calls}   ({len(calls_o)} vs {len(calls_c)} calls)")
    import difflib
    sm = difflib.SequenceMatcher(None, calls_o, calls_c, autojunk=False)
    shown = 0
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == "equal":
            continue
        shown += 1
        if shown > 12:
            print("   ...")
            break
        print(f"  {tag}: original[{i1}:{i2}] {[c[:60] for c in calls_o[i1:i2]]}")
        print(f"  {' ' * len(tag)}  candidate[{j1}:{j2}] {[c[:60] for c in calls_c[j1:j2]]}")
    if not shown:
        print("  calls identical in order")
    for k in range(max(len(orig), len(cand))):
        a = (orig[k][0] + " " + str(orig[k][1])) if k < len(orig) else ""
        c = (cand[k][0] + " " + str(cand[k][1])) if k < len(cand) else ""
        flag = " " if a.split(" ")[0:1] == c.split(" ")[0:1] else "!"
        print(f"{flag} {a[:68]:68s} | {c[:68]}")


if __name__ == "__main__":
    main()
