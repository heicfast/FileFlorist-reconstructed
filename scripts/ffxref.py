#!/usr/bin/env python3
"""Reverse xref: which original functions call a given address (stub, helper, …)?

Usage: FF_REPO=<repo> python3 -I scripts/ffxref.py <query|0xADDR> [...more queries]
  A query is a symbol-name substring (e.g. 'registerAndReturnError') or an
  address (0x1005fd1c0).  Every query is resolved to target addresses, then
  every function in the stab table (all 114 source files) is disassembled and
  scanned for bl/b/tail calls to those targets.  Output groups by query, then
  lists callers as `0xADDR [size] demangled name  (file.swift)`.

Options: --file X.swift   restrict callers to one source file
         --max N          cap callers per query (default 40)
"""
import sys, os, re, bisect
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fffn
import fffile
from capstone import Cs, CS_ARCH_ARM64, CS_MODE_ARM


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    only = None
    if "--file" in sys.argv:
        only = sys.argv[sys.argv.index("--file") + 1]
        args = [a for a in args if a != only]
    cap = 40
    if "--max" in sys.argv:
        cap = int(sys.argv[sys.argv.index("--max") + 1])
        args = [a for a in args if a != str(cap)]
    data, segs, sects, syms, dem, binds, stubmap, objcstub, md = fffn.load()
    st = fffile.stabs()
    # resolve queries
    targets = {}   # addr -> query
    for q in args:
        if q.startswith("0x"):
            targets[int(q, 16)] = q
            continue
        hits = [(a, n) for a, n in syms.items() if q in n]
        if not hits:
            print(f"== no symbol contains {q!r}")
            continue
        for a, n in hits:
            targets[a] = q
        print(f"== {q!r}: {len(hits)} target(s): " + ", ".join(f"{a:#x} {fffn.fmt_name(n, dem)[:60]}" for a, n in hits[:6]))
    if not targets:
        return
    # all functions: (addr, size, name, file)
    funcs = []
    for f, info in st.items():
        for a, sz, nm in info.get("funcs", []):
            if isinstance(a, str):
                a = int(a, 16)
            funcs.append((a, int(sz), nm, f))
    funcs.sort()
    addrs = [f[0] for f in funcs]
    md_cs = Cs(CS_ARCH_ARM64, CS_MODE_ARM)
    md_cs.skipdata = True
    callers = {a: [] for a in targets}
    for a, sz, nm, f in funcs:
        if sz <= 0:
            continue
        if only and f != only:
            continue
        code = fffn.vm2off(segs, a)
        if code is None:
            continue
        off, length = code if isinstance(code, tuple) else (code, sz)
        try:
            chunk = data[off:off + sz]
        except Exception:
            continue
        for ins in md_cs.disasm(chunk, a):
            if ins.mnemonic in ("bl", "b") and ins.op_str.startswith("#0x"):
                t = int(ins.op_str[1:], 16)
                if t in targets:
                    callers[t].append((a, sz, nm, f, ins.address, ins.mnemonic))
    for t, q in targets.items():
        seen = set()
        rows = []
        for a, sz, nm, f, ia, mn in sorted(callers[t]):
            if a in seen:
                continue
            seen.add(a)
            rows.append(f"  {a:#x} [{sz:5d}] {fffn.fmt_name(nm, dem)[:150]}  ({f})  @{ia:#x} {mn}")
        print(f"-- {q} -> {t:#x}: {len(rows)} caller(s)")
        for r in rows[:cap]:
            print(r)


if __name__ == "__main__":
    main()
