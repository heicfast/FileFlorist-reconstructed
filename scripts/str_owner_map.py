#!/usr/bin/env python3
"""str_owner_map.py — which functions OWN each C string of the original File Florist arm64
binary, directly or through static data (complements str_xref.py, which finds the
adrp+add code references).

Scans every function of the debug map (N_FUN stabs) for `adrp+add` pairs that land
in __cstring / __oslogstring / __swift5_reflstr / __const, and records which
function (and which .o file = original source file) references each string.

Usage:
  FF_REPO=<repo> python3 -I scripts/str_owner_map.py --build            # (re)build analysis/STR_OWNERS.json
  FF_REPO=<repo> python3 -I scripts/str_owner_map.py --string "text"   # functions referencing a string
  FF_REPO=<repo> python3 -I scripts/str_owner_map.py --regex "pat"     # strings matching, with referencing files
  FF_REPO=<repo> python3 -I scripts/str_owner_map.py --missing REV.json --json OUT
       # join a rev_lit_audit.json: per .o file, the original strings no source has
  FF_REPO=<repo> python3 -I scripts/str_owner_map.py --file "TidyCore/HistoryView"   # all strings a file's functions use
"""
import os, re, sys, json, bisect, collections
import capstone

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402

ROOT = ff_fn.ROOT
OUT = os.path.join(ROOT, "analysis/STR_OWNERS.json")


def build():
    b = ff_fn.Bin()
    b.cache = ff_fn.load_cache()
    groups = ff_fn.debug_map(b)
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    cs_lo = None
    cs_hi = None
    for segname, sectname, addr, size, offset, flags, r1, r2 in b.sects:
        if sectname in ("__cstring", "__oslogstring", "__swift5_reflstr", "__constg_swiftt"):
            cs_lo = addr if cs_lo is None else min(cs_lo, addr)
            cs_hi = (addr + size) if cs_hi is None else max(cs_hi, addr + size)
    refs = collections.defaultdict(set)   # (addr, text) -> {(fn_addr, fn_name, file)}
    targets = collections.defaultdict(set)  # outlined target -> referencing functions
    const_lo = const_hi = None
    for segname, sectname, addr, size, offset, flags, r1, r2 in b.sects:
        if sectname in ("__constg_swiftt", "__const", "__swift5_capture", "__swift5_types", "__swift5_mpenum", "__swift5_fieldmd", "__swift5_typeref") \
                or (segname in ("__DATA_CONST", "__DATA") and not sectname.startswith("__")):
            const_lo = addr if const_lo is None else min(const_lo, addr)
            const_hi = (addr + size) if const_hi is None else max(const_hi, addr + size)
    nfun = 0
    for (module, base), fns in groups.items():
        for fn in fns:
            if fn.get("stab") != "FUN" or not fn["size"]:
                continue
            addr, size = fn["addr"], fn["size"]
            o = b.vm2off(addr)
            if o is None:
                continue
            nfun += 1
            code = b.data[o:o + size]
            pages = {}
            for ins in md.disasm(code, addr):
                m, ops = ins.mnemonic, ins.operands
                if m == "adrp" and len(ops) == 2:
                    pages[ops[0].reg] = ops[1].imm
                elif m == "add" and len(ops) == 3 and ops[1].type == capstone.arm64.ARM64_OP_REG \
                        and ops[2].type == capstone.arm64.ARM64_OP_IMM and pages.get(ops[1].reg) is not None:
                    t = pages[ops[1].reg] + ops[2].imm
                    pages[ops[0].reg] = None
                    if cs_lo is not None and cs_lo <= t < cs_hi:
                        s = b.cstr(t)
                        if s is not None and not s.startswith("_$s"):
                            refs[(t, s)].add((fn["addr"], fn["name"], base))
                    # every other adrp+add target beyond __text (outlined arrays,
                    # String structs, static literals) -> used by the slot layer
                    if const_lo is not None and const_lo <= t < const_hi:
                        targets[t].add((fn["addr"], fn["name"], base))
    allstrs = {}
    for segname, sectname, addr, size, offset, flags, r1, r2 in b.sects:
        if sectname in ("__cstring", "__oslogstring"):
            blob = b.data[offset:offset + size]
            a = addr
            for part in blob.split(b"\0"):
                if part:
                    try:
                        allstrs[a] = part.decode("utf-8")
                    except UnicodeDecodeError:
                        pass
                a += len(part) + 1
    # slot layer: every 8-byte slot whose low 36 bits equal a cstring address is a
    # pointer to that string (chained rebase keeps the low 36 bits intact)
    slots = collections.defaultdict(list)   # cstring addr -> [slot vm addr]
    import struct as _s
    # chained-fixups rebase entries hold the target UNSLID (vmaddr - image base) in
    # the low 36 bits; the upper bits carry next/rebase/skipStart metadata
    image_base = next(vm for (_n, vm, _vs, _fo, _fs) in b.segs if _n == "__TEXT")
    unslid = {a - image_base: a for a in allstrs}
    for name, vmaddr, vmsize, fileoff, filesize in b.segs:
        if name not in ("__TEXT", "__DATA_CONST", "__DATA"):
            continue
        for off in range(fileoff, fileoff + filesize - 7, 8):
            v = _s.unpack_from("<Q", b.data, off)[0]
            a = unslid.get(v & 0xFFFFFFFFF)
            if a is not None and v >> 36:
                slots[a].append(vmaddr + (off - fileoff))
    def owner(slot):
        """functions referencing an outlined object that contains slot (within 0x600 before it)."""
        out = set()
        for t, fs in targets.items():
            if 0 <= slot - t <= 0x600:
                out |= fs
        return out
    data = {"_built_for": os.path.basename(ff_fn.BIN_DEFAULT),
            "strings": [{"addr": a, "text": s,
                         "refs": [{"fn": hex(fa), "name": nm, "file": f} for (fa, nm, f) in sorted(v)]}
                        for ((a, s), v) in sorted(refs.items())],
            "slots": [{"addr": a, "text": text, "slot": [hex(x) for x in sl],
                       "refs": [{"fn": hex(fa), "name": nm, "file": f} for (fa, nm, f) in sorted(set(g for s2 in sl for g in owner(s2)))]}
                      for a, text, sl in sorted(((a2, allstrs[a2], slots[a2]) for a2 in slots if a2 in allstrs), key=lambda kv: kv[0])]}
    json.dump(data, open(OUT, "w"), indent=0)
    print(f"functions scanned: {nfun}; direct-referenced strings: {len(data['strings'])}; "
          f"slotted strings: {len(data['slots'])} -> {OUT}")


def load():
    return json.load(open(OUT))["strings"]


def main():
    argv = sys.argv[1:]
    if "--build" in argv:
        build()
        return
    if not os.path.exists(OUT):
        sys.exit("no analysis/STR_OWNERS.json — run --build first")
    strings = load()
    full = json.load(open(OUT))
    if "--string" in argv:
        want = argv[argv.index("--string") + 1]
        for layer in ("strings", "slots"):
            for s in full[layer]:
                if s["text"] == want:
                    print(f"[{layer}] {s['addr']:#x} slots={s.get('slot')}")
                    for r in s["refs"]:
                        print(f"            {r['file']:28s} {r['fn']}  {r['name'][:150]}")
        return
    if "--regex" in argv:
        pat = re.compile(argv[argv.index("--regex") + 1], re.I)
        n = 0
        for s in strings:
            if pat.search(s["text"]):
                n += 1
                files = sorted(set(r["file"] for r in s["refs"]))
                print(f"{s['addr']:#x}  [{', '.join(files)}]  {s['text'][:150]!r}")
                if "--fns" in argv:
                    for r in s["refs"][:6]:
                        print(f"            {r['fn']} {r['name'][:140]}")
        print(f"-- {n} strings")
        return
    if "--file" in argv:
        want = argv[argv.index("--file") + 1]
        for s in strings:
            if any(want in r["file"] for r in s["refs"]):
                fns = sorted(set(r["fn"] for r in s["refs"] if want in r["file"]))
                print(f"{s['addr']:#x}  {fns[:4]}  {s['text'][:140]!r}")
        return
    if "--missing" in argv:
        rev = json.load(open(argv[argv.index("--missing") + 1]))
        want = set(rev["prose"]) | set(rev.get("other", [])) if "--all" in argv else set(rev["prose"])
        per_file = collections.defaultdict(list)
        noref = []
        seen = set()
        full = json.load(open(OUT))
        lay = [("direct", full["strings"]), ("slot", full.get("slots", []))]
        if "--direct" in argv:
            lay = lay[:1]
        for layer, lst in lay:
            for s in lst:
                if s["text"] in want and s["text"] not in seen:
                    seen.add(s["text"])
                    for f in sorted(set(r["file"] for r in s["refs"])):
                        per_file[f].append(("" if layer == "direct" else "[slot] ") + s["text"])
                    if not s["refs"]:
                        noref.append("[slot only] " + s["text"])
        for w in sorted(want):
            if w not in seen:
                noref.append(w)
        rows = sorted(per_file.items(), key=lambda kv: -len(kv[1]))
        for f, lst in rows:
            print(f"{len(lst):4d}  {f}")
            for t in lst[:int(argv[argv.index('--show') + 1]) if '--show' in argv else 5]:
                print(f"          {t[:120]!r}")
        print(f"-- {sum(len(v) for v in per_file.values())} strings mapped to {len(rows)} .o files; "
              f"{len(noref)} have no direct code reference (static tables / compiler strings)")
        if "--json" in argv:
            json.dump({"per_file": rows, "unreferenced_by_code": noref}, open(argv[argv.index("--json") + 1], "w"), indent=1)
        if "--noref" in argv:
            for t in noref:
                print("NOREF ", t[:160])
        return
    print(__doc__)


if __name__ == "__main__":
    main()
