#!/usr/bin/env python3
"""xref.py — who calls a function (or a range), and what a function calls.

Usage:
  FF_REPO=<repo> python3 -I xref.py NAME_REGEX [--max N]        # callers of every debug-map function whose name matches
  FF_REPO=<repo> python3 -I xref.py @0xADDR [--ctx N] [--max N]  # callers of the function containing ADDR (N insns of context per site)
  FF_REPO=<repo> python3 -I xref.py --range 0xA 0xB             # callers of every function in [A, B)
  FF_REPO=<repo> python3 -I xref.py --callees @0xADDR           # the bl/b targets inside the function at ADDR, resolved

Call-graph edges are read off the raw __text words (bl / b encodings), so one pass
covers the whole binary; every caller is mapped to its debug-map function and
source file.  Branches are listed separately from calls (`b` into another
function is a tail call or a branch island).
"""
import os, re, sys, struct, bisect, collections

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("FF_REPO") or os.path.dirname(HERE)
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402


def text_words(b):
    for segname, sectname, addr, size, offset, flags, r1, r2 in b.sects:
        if sectname == "__text" and segname == "__TEXT":
            return addr, b.data[offset:offset + size]
    raise SystemExit("no __text")


def scan_branches(b):
    """One pass over __text: (site, target, is_call) for every bl / b."""
    base, blob = text_words(b)
    out_calls = []   # (target, site)
    out_branches = []
    n = len(blob) // 4
    words = struct.unpack_from("<%dI" % n, blob, 0)
    for i, w in enumerate(words):
        top = w >> 26
        if top == 0b100101 or top == 0b000101:
            imm = w & 0x03FFFFFF
            if imm & 0x02000000:
                imm -= 0x04000000
            site = base + i * 4
            tgt = site + imm * 4
            (out_calls if top == 0b100101 else out_branches).append((tgt, site))
    return out_calls, out_branches


def main():
    argv = sys.argv[1:]
    if not argv:
        print(__doc__); return
    b = ff_fn.Bin(ff_fn.BIN_DEFAULT)
    b.cache = ff_fn.load_cache()
    groups = ff_fn.debug_map(b)
    allfns = []
    for (mod, base), lst in groups.items():
        for f in lst:
            f["file"] = f"{mod}/{base}"
            allfns.append(f)
    fun = sorted((f["addr"], f["addr"] + max(f["size"], 4), f["name"], f["file"]) for f in allfns if f["stab"] == "FUN")
    fstarts = [x[0] for x in fun]

    def enclosing(a):
        i = bisect.bisect_right(fstarts, a) - 1
        if i < 0:
            return None
        s, e, n, fl = fun[i]
        return (n, fl) if a < e else None

    mode = "callers"
    if argv[0] in ("--range", "--callees"):
        mode = argv[0][2:]; argv = argv[1:]
    mx = 40
    if "--max" in argv:
        mx = int(argv[argv.index("--max") + 1]); argv.remove("--max"); argv.remove(str(mx))
    ctx = 0
    if "--ctx" in argv:
        ctx = int(argv[argv.index("--ctx") + 1]); argv.remove("--ctx"); argv.remove(str(ctx))

    calls, branches = scan_branches(b)
    if mode == "callees":
        addr = int(argv[0].lstrip("@"), 0)
        enc = enclosing(addr)
        if not enc:
            raise SystemExit(f"no debug-map function at 0x{addr:x}")
        s = fun[bisect.bisect_right(fstarts, addr) - 1][0]
        e = fun[bisect.bisect_right(fstarts, addr) - 1][1]
        print(f"== 0x{s:x} (+0x{e-s:x}) {enc[0][:200]}  [{enc[1]}]")
        for tgt, site in calls:
            if s <= site < e:
                nm = enclosing(tgt)
                label = nm[0] if nm else (b.stub_names.get(tgt) or (lambda sn: (sn[1] if sn else hex(tgt)))(b.sym(tgt)))
                print(f"  0x{site:x}: bl 0x{tgt:x}  {label[:230]}")
        for tgt, site in branches:
            if s <= site < e and not (s <= tgt < e):
                nm = enclosing(tgt)
                label = nm[0] if nm else (b.stub_names.get(tgt) or (lambda sn: (sn[1] if sn else hex(tgt)))(b.sym(tgt)))
                print(f"  0x{site:x}: b  0x{tgt:x}  {label[:230]}  (tail call / island)")
        return

    # --- callers
    if mode == "range":
        lo, hi = int(argv[0], 0), int(argv[1], 0)
        sel = [x for x in fun if lo <= x[0] < hi]
    else:
        a0 = argv[0]
        if a0.startswith("@"):
            addr = int(a0[1:], 0)
            enc = enclosing(addr)
            if not enc:
                raise SystemExit(f"no debug-map function at 0x{addr:x}")
            sel = [x for x in fun if x[0] <= addr < x[1]]
        else:
            pat = re.compile(a0)
            sel = [x for x in fun if pat.search(x[2])][:mx]
    starts = {x[0] for x in sel}
    caller_of = collections.defaultdict(list)
    for tgt, site in calls:
        if tgt in starts:
            caller_of[tgt].append(site)
    tail_of = collections.defaultdict(list)
    for tgt, site in branches:
        if tgt in starts:
            tail_of[tgt].append(site)
    for s, e, n, fl in sel:
        sites = sorted(set(caller_of.get(s, [])) | set(tail_of.get(s, [])))
        print(f"== 0x{s:x} (+0x{e-s:x}) {n[:240]}  [{fl}]  callers: {len(sites)}")
        seen = collections.OrderedDict()
        for site in sites:
            enc = enclosing(site)
            key = (enc[0] if enc else "?", enc[1] if enc else "?")
            seen.setdefault(key, []).append(site)
        for (cn, cfl), ss in seen.items():
            print(f"   <- {cfl}: {cn[:200]}")
            for site in ss:
                print(f"        @0x{site:x}")
                if ctx:
                    print(ff_fn.dump(b, site - 4 * ctx, 4 * (2 * ctx + 1)))


if __name__ == "__main__":
    main()
