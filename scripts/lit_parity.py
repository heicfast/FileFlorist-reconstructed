#!/usr/bin/env python3
"""Literal parity: every string / double / small-int literal the ORIGINAL function
body references, checked against the reconstructed source body.

Usage:
    python3 -I lit_parity.py 0xADDR [size]                 # one function
    python3 -I lit_parity.py --row 0xADDR                 # one fn_parity row (auto size + source)
    python3 -I lit_parity.py --parity /tmp/fn_parity.json --module TidyCore --min-size 800
                                                          # every row: count of literals missing
Prints per literal:  OK / MISSING(body) / ELSEWHERE(file) / ABSENT(module).

Extraction (arm64, Release, no specialization):
  * adrp+add / adrp+ldr(->GOT ignored)  landing in __TEXT,__cstring / __const -> C string
  * Swift small strings: mov/movk pairs + stp / bl argument pairs (<= 15 bytes)
  * fmov d#,imm  and  adrp+ldr d#,[x,#off] literal-pool doubles
  * mov w/x #imm  (ints >= 2, excluding shift/pointer forms)
"""
import sys, os, re, json, struct, argparse
import capstone

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("FF_REPO") or os.path.join(os.path.dirname(HERE), "repo")
sys.path.insert(0, HERE)
import ffdis2  # noqa: E402

_data = None
def load():
    global _data
    if _data is None:
        _data = ffdis2.load(ffdis2.BIN_DEFAULT)
    return _data


def cstr_at(data, segs, a, maxlen=400):
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if vmaddr <= a < vmaddr + vmsize:
            o = fileoff + (a - vmaddr)
            break
    else:
        return None
    end = data.find(b"\0", o, o + maxlen)
    if end < 0:
        return None
    s = data[o:end]
    try:
        t = s.decode("utf8")
    except UnicodeDecodeError:
        return None
    if not t or any(ord(c) < 32 and c not in "\t\n" for c in t):
        return None
    return t


def sect_of(sects, a):
    for seg, sect, addr, size, off in sects:
        if addr <= a < addr + size:
            return seg, sect
    return None


def extract(addr, size):
    data, segs, sects, syms = load()
    def vm2off(a):
        for name, vmaddr, vmsize, fileoff, filesize in segs:
            if vmaddr <= a < vmaddr + vmsize:
                return fileoff + (a - vmaddr)
        return None
    o = vm2off(addr)
    code = data[o:o + size]
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    adrp = {}
    strings, doubles, ints = [], [], []
    ss_val = {}
    for ins in md.disasm(code, addr):
        m, ops = ins.mnemonic, ins.operands
        if m == "adrp":
            adrp[ops[0].reg] = ops[1].imm
            continue
        if m == "add" and len(ops) == 3 and ops[1].type == capstone.arm64.ARM64_OP_REG and ops[1].reg in adrp \
                and ops[2].type == capstone.arm64.ARM64_OP_IMM:
            a = adrp[ops[1].reg] + ops[2].imm
            s = cstr_at(data, segs, a)
            if s is not None:
                strings.append(s)
            continue
        if m == "ldr" and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_MEM and ops[1].mem.base in adrp \
                and ops[0].type == capstone.arm64.ARM64_OP_REG and ("d" in ins.reg_name(ops[0].reg) or "q" in ins.reg_name(ops[0].reg)):
            a = adrp[ops[1].mem.base] + ops[1].mem.disp
            off = vm2off(a)
            if off is not None:
                raw = data[off:off + 8]
                if len(raw) == 8:
                    doubles.append(struct.unpack("<d", raw)[0])
            continue
        if m == "fmov" and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_IMM:
            v = ops[1].imm
            if ins.reg_name(ops[0].reg).startswith("d"):
                doubles.append(struct.unpack("<d", struct.pack("<Q", v & 0xFFFFFFFFFFFFFFFF))[0])
            continue
        if m in ("mov", "movz") and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_IMM and ops[0].type == capstone.arm64.ARM64_OP_REG:
            r = ops[0].reg
            ss_val[r] = ops[1].imm & 0xFFFFFFFFFFFFFFFF
            v = ops[1].imm
            if 2 <= v < 100000 and ins.reg_name(r).startswith("w"):
                ints.append(v)
            elif 2 <= v < 100000 and ins.reg_name(r).startswith("x") and v < 10000:
                ints.append(v)
            continue
        if m == "movk" and ops[0].type == capstone.arm64.ARM64_OP_REG and ops[1].type == capstone.arm64.ARM64_OP_IMM:
            r = ops[0].reg
            if r in ss_val:
                sh = ops[2].imm if len(ops) == 3 else (ops[1].shift.value if ops[1].shift.type != 0 else 0)
                ss_val[r] = (ss_val[r] & ~(0xFFFF << sh)) | ((ops[1].imm & 0xFFFF) << sh)
                if sh == 48:
                    disc = (ss_val[r] >> 56) & 0xFF
                    if 0xE1 <= disc <= 0xEF or 0xE0 == disc:
                        n = disc - 0xE0
                        raw = ss_val[r].to_bytes(8, "little")[:n]
                        try:
                            s = raw.decode("utf8")
                            if s and s.isprintable():
                                strings.append(s)
                        except UnicodeDecodeError:
                            pass
            continue
        if m in ("stp", "stur", "str") and ops and ops[0].type == capstone.arm64.ARM64_OP_REG:
            # stp xA, xB -> small string (xA low 8 bytes, xB high 7 bytes + discriminator)
            if m == "stp" and len(ops) == 3 and ops[1].type == capstone.arm64.ARM64_OP_REG and ops[0].reg in ss_val and ops[1].reg in ss_val:
                disc = (ss_val[ops[1].reg] >> 56) & 0xFF
                if 0xE1 <= disc <= 0xEF:
                    n = disc - 0xE0
                    raw = ss_val[ops[0].reg].to_bytes(8, "little") + (ss_val[ops[1].reg] & ((1 << 56) - 1)).to_bytes(7, "little")
                    try:
                        s = raw[:n].decode("utf8")
                        if s and s.isprintable():
                            strings.append(s)
                    except UnicodeDecodeError:
                        pass
            for op in ops:
                if op.type == capstone.arm64.ARM64_OP_REG:
                    ss_val.pop(op.reg, None)
            continue
        if m in ("bl", "blr"):
            for r in (capstone.arm64.ARM64_REG_X0, capstone.arm64.ARM64_REG_X1,
                      capstone.arm64.ARM64_REG_X2, capstone.arm64.ARM64_REG_X3,
                      capstone.arm64.ARM64_REG_X8, capstone.arm64.ARM64_REG_X9, capstone.arm64.ARM64_REG_X16, capstone.arm64.ARM64_REG_X17):
                ss_val.pop(r, None)
            continue
        if m in ("cmp", "subs", "cmn") and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_IMM:
            v = ops[1].imm
            if 2 <= v < 100000 and ins.reg_name(ops[0].reg).startswith("w"):
                ints.append(v)
            continue
        # kill dest-reg tracking for other writes
        if ops and ops[0].type == capstone.arm64.ARM64_OP_REG and m not in ("str", "stp", "cmp", "tst", "b", "cbz", "cbnz", "tbz", "tbnz", "blr", "br"):
            ss_val.pop(ops[0].reg, None)
    # dedupe keep order
    def dd(seq):
        seen, out = set(), []
        for x in seq:
            k = repr(x)
            if k not in seen:
                seen.add(k)
                out.append(x)
        return out
    return dd(strings), dd(doubles), dd(ints)


def norm(s):
    s = s.replace("\u2019", "'").replace("\u2018", "'").replace("\u201c", '"').replace("\u201d", '"').replace("\u2013", "-").replace("\u2014", "-").replace("\u2026", "...")
    return s


def swift_body(file, line, maxlines=400):
    lines = open(os.path.join(ROOT, "Sources", file), encoding="utf8").read().split("\n")
    # line is 1-based start of decl; find the matching closing brace
    depth, started, end = 0, False, line - 1
    for k in range(line - 1, min(line - 1 + maxlines, len(lines))):
        s = re.sub(r'"(?:[^"\\]|\\.)*"', '""', lines[k])
        s = re.sub(r"//.*", "", s)
        depth += s.count("{") - s.count("}")
        if "{" in s:
            started = True
        if started and depth <= 0:
            end = k
            break
    return "\n".join(lines[line - 1:end + 1]), lines


def check(strings, doubles, ints, body_text, file_text, module_text):
    res = []
    b = norm(body_text)
    for s in strings:
        ns = norm(s)
        if len(ns) < 3 or not re.search(r"[A-Za-z]{2}| [A-Za-z]", ns) and not re.search(r"[A-Za-z]", ns):
            continue
        st = None
        if ns in b:
            st = "OK"
        elif ns in file_text:
            st = "ELSEWHERE(file)"
        elif ns in module_text:
            st = "ELSEWHERE(module)"
        else:
            st = "ABSENT(module)"
        res.append(("str", s, st))
    for d in doubles:
        if d in (0.0, 1.0, -1.0, 0.5, 2.0, 10.0, 100.0, 1000.0):
            continue
        cand = ["%g" % d, "%.1f" % d, "%.2f" % d, "%.3f" % d, "%.4f" % d, "%.5f" % d, "%.6f" % d, repr(d)]
        if any(c in body_text for c in cand):
            st = "OK"
        elif any(c in file_text for c in cand):
            st = "ELSEWHERE(file)"
        elif any(c in module_text for c in cand):
            st = "ELSEWHERE(module)"
        else:
            st = "ABSENT(module)"
        res.append(("dbl", d, st))
    for v in ints:
        t = str(v)
        if re.search(r"(?<![\w.])" + t + r"(?![\w.])", body_text):
            st = "OK"
        elif re.search(r"(?<![\w.])" + t + r"(?![\w.])", file_text):
            st = "ELSEWHERE(file)"
        else:
            st = "ABSENT(module)"
        res.append(("int", v, st))
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("addr", nargs="?")
    ap.add_argument("size", nargs="?", type=lambda x: int(x, 0))
    ap.add_argument("--row", help="addr key in the fn_parity json")
    ap.add_argument("--parity", help="fn_parity json: scan every row")
    ap.add_argument("--module", default="")
    ap.add_argument("--min-size", type=int, default=0)
    ap.add_argument("--show", default="missing", choices=["missing", "all", "none"])
    ap.add_argument("--ints", action="store_true", help="also show int literals")
    a = ap.parse_args()
    rows = None
    if a.parity or a.row:
        rows = json.load(open(a.parity or "/tmp/fn_parity.json"))["rows"]
    if a.row:
        r = [r for r in rows if r["addr"] == a.row][0]
        a.addr, a.size = r["addr"], r["size"]
        print(r["name"][:120], "->", r["src"])
    if a.parity:
        mod_text = {}
        out = []
        for r in rows:
            if a.module and r["module"] != a.module:
                continue
            if r["size"] < a.min_size:
                continue
            strings, doubles, ints = extract(int(r["addr"], 16), r["size"])
            f, l = r["src"].split(":")
            path = os.path.join(ROOT, "Sources", r["module"], f)
            if r["module"] not in mod_text:
                mod_text[r["module"]] = norm("".join(open(os.path.join(ROOT, "Sources", r["module"], x), encoding="utf8").read() for x in sorted(os.listdir(os.path.join(ROOT, "Sources", r["module"]))) if x.endswith(".swift")))
            body, _ = swift_body(os.path.join(r["module"], f), int(l))
            body = norm(body)
            file_text = norm(open(path, encoding="utf8").read())
            res = check(strings, doubles, ints, body, file_text, mod_text[r["module"]])
            miss_body = [x for x in res if x[2] != "OK" and x[0] != "int"]
            absent = [x for x in res if x[2] == "ABSENT(module)" and x[0] != "int"]
            tot = [x for x in res if x[0] != "int"]
            out.append((len(miss_body), len(absent), len(tot), r, miss_body))
        out.sort(key=lambda t: (-t[1], -t[0]))
        for nb, na, nt, r, mb in out:
            print("0x%s %5d  missing-in-body %2d (absent %d / %d literals) %-8s %-22s %s" % (r["addr"], r["size"], nb, na, nt, r["module"], r["src"], r["name"][:100]))
            if a.show != "none":
                for kind, val, st in mb[:12]:
                    print("      %-9s %s  %r" % (st, kind, val[:90] if isinstance(val, str) else val))
        return
    strings, doubles, ints = extract(int(a.addr, 16), a.size)
    print("== 0x%x +%d: %d strings, %d doubles, %d ints" % (int(a.addr, 16), a.size, len(strings), len(doubles), len(ints)))
    for s in strings:
        print("  str  %r" % s)
    for d in doubles:
        print("  dbl  %r" % d)
    if a.ints:
        print("  int ", ints)


if __name__ == "__main__":
    main()
