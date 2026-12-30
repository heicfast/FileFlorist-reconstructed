#!/usr/bin/env python3
"""ff_xref.py — which functions reference a string (or an address) in the original.

Usage:
  FF_REPO=<repo> python3 -I ff_xref.py "text"            # functions whose code takes the
                                                          # address of a __cstring equal to /
                                                          # containing `text` (adrp+add)
  FF_REPO=<repo> python3 -I ff_xref.py --addr 0xADDR     # functions referencing ADDR
  FF_REPO=<repo> python3 -I ff_xref.py --all "text"      # also list every __cstring hit

The reverse of `ff_fn.py --strings`: the literal audit (lit_audit.py) says a
repo literal is absent from the binary; this says which original function
holds the wording that replaced it.
"""
import os, re, sys, struct, bisect
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn
import capstone

ROOT = os.environ.get("FF_REPO") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
b = ff_fn.Bin(os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"))
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_ARM)
md.detail = True

args = sys.argv[1:]
mode_all = False
if args and args[0] == "--all":
    mode_all = True
    args = args[1:]
targets = {}
if args and args[0] == "--addr":
    targets[int(args[1], 16)] = "<addr>"
else:
    needle = args[0].encode("utf-8")
    cs = [s for s in b.sects if s[1] == "__cstring"]
    for seg, name, addr, size, off, flags, r1, r2 in cs:
        blob = b.data[off:off + size]
        start = 0
        while True:
            i = blob.find(needle, start)
            if i < 0:
                break
            # walk back to the string's start
            j = blob.rfind(b"\0", 0, i) + 1
            k = blob.find(b"\0", i)
            s = blob[j:k]
            if blob[j:i].count(b"\0") == 0:
                targets[addr + j] = s.decode("utf-8", "replace")
            start = i + 1

b.cache = ff_fn.load_cache()
dm = []
for (mod, base), lst in ff_fn.debug_map(b).items():
    for f in lst:
        if f["stab"] == "FUN" and f["size"]:
            dm.append((f["addr"], f["size"], f"{mod}/{base}", f["name"]))
hits = {}
for fa, fsz, fname, name in dm:
    if not fsz or fsz > 200000:
        continue
    o = b.vm2off(fa)
    if o is None:
        continue
    code = b.data[o:o + fsz]
    pages = {}
    for ins in md.disasm(code, fa):
        m = ins.mnemonic
        if m == "adrp":
            pages[ins.operands[0].reg] = ins.operands[1].imm
        elif m == "add" and len(ins.operands) == 3 and ins.operands[2].type == capstone.arm64.ARM64_OP_IMM:
            src = ins.operands[1].reg
            if src in pages:
                t = pages[src] + ins.operands[2].imm
                if t in targets:
                    hits.setdefault(name, set()).add(t)
        elif m == "ldr" and len(ins.operands) == 2:
            # ldr xN, [xM, #imm] with page base (GOT / literal pool) — not a cstring
            pass

for name in sorted(hits):
    for t in sorted(hits[name]):
        tag = targets[t] if mode_all or targets[t] == "<addr>" else targets[t][:80]
        print(f"{name}\n      <- 0x{t:x} {tag!r}")
if not hits:
    print("no function references", args)
