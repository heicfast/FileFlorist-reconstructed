#!/usr/bin/env python3
"""statics_inventory.py — every static table of the original binary, decoded.

Walks the nlist for `outlined read-only object #N of <owner>` symbols (the constant
arrays Swift emits for `static let`/local literals) and `one-time initialization
function for <name>` symbols, groups them by owner, and decodes every outlined
object that is a Swift Array<String> storage (scripts/const_array.py).  For each
owner: the storage global if any (`static TidyCore.X.name : T`), the initializer
function (address, size, .o file) when it survived dead-stripping, and the arrays.

Usage: FF_REPO=<repo> python3 -I scripts/statics_inventory.py [--json OUT] [--only REGEX]
          [--no-data]   just the owner table
"""
import os, re, sys, json, collections, struct
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn, const_array  # noqa: E402

b = ff_fn.Bin()
b.cache = ff_fn.load_cache()
groups = ff_fn.debug_map(b)

argv = sys.argv[1:]
only = re.compile(argv[argv.index("--only") + 1]) if "--only" in argv else None
SHOW = "--no-data" not in argv

# 1. all symbols (nlist) of interest
kind_of = {}
objs = collections.defaultdict(list)      # owner -> [(addr, name)]
inits = {}                                # owner -> (addr, size, file)
storage = {}                              # owner -> (addr, demangled)
pat_obj = re.compile(r"outlined (?:read-only object|variable)(?: #(\d+))? of (.*)$")
for n_type, n_sect, n_desc, n_value, name in b.nlist:
    if n_type not in (0x26, 0x20, 0xe, 0xf) and n_type != 0x24:
        continue
    dem = b.cache.get(name, name)
    m = pat_obj.match(dem)
    if m and n_type in (0x26, 0xe):
        owner = m.group(2).strip()
        objs[owner].append((n_value, dem))
    elif n_type == 0x24 and not name and False:
        pass

# functions from the debug map (N_FUN)
for (mod, base), fns in groups.items():
    for f in fns:
        if f.get("stab") != "FUN" or not f["size"]:
            continue
        n = f["name"]
        m = re.match(r"(?:variable initialization expression of|one-time initialization function for) (.*)$", n)
        if n.startswith("one-time initialization function for "):
            owner = n[len("one-time initialization function for "):]
            inits[owner] = (f["addr"], f["size"], f"{mod}/{base}")
        elif n.startswith("static ") and ("." in n):
            pass
# storage globals (STSYM) named `static Tidy...name : T`
for n_type, n_sect, n_desc, n_value, name in b.nlist:
    if n_type != 0x26:
        continue
    dem = b.cache.get(name, name)
    m = re.match(r"static ((?:[A-Za-z_][A-Za-z0-9_]*\.)+([A-Za-z_][A-Za-z0-9_]*)) : (.*)$", dem)
    if m and m.group(2) not in ("allCases", "empty", "shared", "default"):
        storage.setdefault(m.group(2), []).append((n_value, dem))

owners = sorted(set(objs) | set(inits), key=lambda s: (min([a for a, _ in objs.get(s, [])] or [inits.get(s, (0,))[0]])))
rows = []
for owner in owners:
    if only and not only.search(owner):
        continue
    base = owner.split(" of ")[0]
    base = re.sub(r"^closure #\d+ .* in ", "", base)
    short = base.split(" in ")[0] if " in " in base else base
    key = re.search(r"(?:for|of static [^(]*\.|of)(?:\s+closure #\d+ \([^)]*\) -> \S+ in)?\s*(?:variable initialization expression of static [^(]*\.)?([A-Za-z_][A-Za-z0-9_]*)", base)
    arrays = []
    total = 0
    kinds = collections.Counter()
    for a, dem in sorted(objs.get(owner, [])):
        arr = const_array.decode_array(a)
        if isinstance(arr, list):
            arrays.append((a, arr))
            total += len(arr)
            kinds["[String]"] += 1
        else:
            kinds["other"] += 1
    short_owner = owner[len("one-time initialization function for "):] if owner.startswith("one-time initialization function for ") else owner
    rows.append({
        "owner": owner, "file": inits.get(short_owner, (None, None, None))[2],
        "init": (hex(inits[short_owner][0]), inits[short_owner][1]) if short_owner in inits else None,
        "objects": len(objs.get(owner, [])), "string_arrays": len(arrays), "strings": total,
        "kinds": dict(kinds), "storage": [d for _a, d in storage.get(owner.split(" in ")[0].split()[-1], [])] if owner in inits else [],
        "arrays": [(hex(a), arr) for a, arr in arrays],
    })

# --file MOD/Base: every owner the file owns, each array as a Swift literal, the
# initializer classified by its call targets (set-literal / array-literal / other)
if "--file" in argv:
    want = argv[argv.index("--file") + 1]
    import capstone
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    def classify(owner):
        short_owner = owner[len("one-time initialization function for "):] if owner.startswith("one-time initialization function for ") else None
        if short_owner not in inits:
            return "no-init"
        a, size, _f = inits[short_owner]
        code = b.data[b.vm2off(a):b.vm2off(a) + size]
        calls, notes = set(), set()
        pages, regs = {}, {}
        for ins in md.disasm(code, a):
            ops = ins.operands
            m = ins.mnemonic
            if m == "adrp" and len(ops) == 2:
                pages[ops[0].reg] = ops[1].imm
            elif m == "add" and len(ops) == 3 and ops[2].type == capstone.arm64.ARM64_OP_IMM and pages.get(ops[1].reg) is not None:
                regs[ops[0].reg] = pages[ops[1].reg] + ops[2].imm
            elif m == "ldr" and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_MEM and pages.get(ops[1].mem.base) is not None:
                t = pages[ops[1].mem.base] + ops[1].mem.disp
                nm = fx_got.get(str(t)) or storage_at.get(t)
                if nm:
                    notes.add(nm[:60])
            elif m in ("bl", "b") and ops and ops[0].type == capstone.arm64.ARM64_OP_IMM:
                t = ops[0].imm
                nm = b.stub_names.get(t) if hasattr(b, "stub_names") else None
                if not nm:
                    sym = b.sym(t)
                    nm = b.cache.get(sym[1], sym[1]) if sym else ""
                if nm:
                    calls.add(re.sub(r"\s+", " ", nm)[:70])
        kind = "other " + " | ".join(sorted(calls))[:200]
        if any("_SetStorage" in c and "allocate" in c for c in calls):
            kind = "set-literal" if not any(re.search(r"formUnion|union|filter|\\bmap\b|compactMap", c) for c in calls) else "set-derived"
        elif any("_createNewBuffer" in c for c in calls):
            kind = "map/filter"
        elif len(calls) <= 2 and any("allocate" in c or "_swift_allocObject" in c for c in calls):
            kind = "array-literal(heap)"
        elif not calls or all("_swift_" in c for c in calls):
            kind = "array-literal"
        return kind
    fx_got = json.load(open(os.path.join(ff_fn.ROOT, "analysis/FF_FIXUPS.json")))["got"]
    storage_at = {}
    for _t, _n, _d, _v, _nm in b.nlist:
        if _t == 0x26 and _nm:
            storage_at[_v] = b.cache.get(_nm, _nm)
    for owner in owners:
        short_owner = owner[len("one-time initialization function for "):] if owner.startswith("one-time initialization function for ") else None
        arrays = []
        seen = set()
        for a, _d in sorted(objs.get(owner, [])):
            if a in seen:
                continue
            seen.add(a)
            arr = const_array.decode_array(a)
            if isinstance(arr, list):
                arrays.append((a, arr))
        if not arrays:
            continue
        f = None
        if short_owner in inits:
            f = inits[short_owner][2]
        else:
            for _a, dem in storage.get(short_owner, ()):
                mm = re.match(r"static ((?:[A-Za-z_][A-Za-z0-9_]*\.)+)[A-Za-z_][A-Za-z0-9_]* : ", dem)
                if mm and mm.group(1)[:-1] in type_file_global:
                    f = type_file_global[mm.group(1)[:-1]]
                    break
        if f != want:
            continue
        globals_here = [d for _a, d in storage.get(short_owner, [])]
        print(f"== {owner[:100]}  [{classify(owner)}]  init {inits.get(short_owner, ('-','-','-'))[:2]}")
        for d in globals_here:
            print(f"   storage: {d}")
        for a, arr in arrays:
            print(f"   {a:#x} ({len(arr)}): [" + ", ".join(json.dumps(x, ensure_ascii=False) for x in arr) + "]")
    sys.exit(0)

fm = json.load(open(os.path.join(ff_fn.ROOT, "analysis/FF_FILE_MAP.json")))
type_file = {}
type_file_global = {}
for f, types in fm.items():
    tf = f if "/" in f else ("TidyCore/" + f if "Tidy" not in f.split("/")[0] else f)
    for t in types:
        type_file[t] = tf
        type_file_global[t] = tf

# --parity: which of each owner's strings does the reconstructed source file contain?
if "--parity" in argv:
    def owner_file(owner):
        short_owner = owner[len("one-time initialization function for "):] if owner.startswith("one-time initialization function for ") else None
        if short_owner in inits:
            return inits[short_owner][2], short_owner
        for _a, dem in storage.get(short_owner, ()):
            m = re.match(r"static ((?:[A-Za-z_][A-Za-z0-9_]*\.)+[A-Za-z_][A-Za-z0-9_]*) : ", dem)
            if m:
                typ = ".".join(m.group(1).split(".")[:-1])
                if typ in type_file:
                    tf = type_file[typ]
                    return (tf if "/" in tf else "TidyCore/" + tf), short_owner
        m = re.match(r"(?:closure #\d+ \([^)]*\) -> \S+ in )?(?:variable initialization expression of static )?([A-Za-z_][A-Za-z0-9_.]*?)(?:\.|$)", owner)
        return None, short_owner
    cache = {}
    def has(path, s):
        if path not in cache:
            try:
                cache[path] = open(os.path.join(ff_fn.ROOT, "Sources", path.split("/")[0], path.split("/")[1] + ".swift"), encoding="utf-8").read() \
                    if "/" in path else ""
            except FileNotFoundError:
                cache[path] = ""
        return s in cache[path]
    per = collections.defaultdict(lambda: [0, 0, []])
    for owner in owners:
        arrays = [(a, const_array.decode_array(a)) for a, _d in objs.get(owner, [])]
        arrays = [(a, arr) for a, arr in arrays if isinstance(arr, list)]
        if not arrays:
            continue
        f, nm = owner_file(owner)
        if not f:
            continue
        for _a, arr in arrays:
            for st in arr:
                per[f][1] += 1
                if has(f, st):
                    per[f][0] += 1
                elif len(per[f][2]) < 4:
                    per[f][2].append(st)
    tot_p = tot_t = 0
    for f, (p, t, miss) in sorted(per.items(), key=lambda kv: (kv[1][0] / kv[1][1], -kv[1][1])):
        tot_p += p
        tot_t += t
        flag = "" if p == t else "  <--"
        print(f"{p:4d}/{t:4d} {p / t:5.0%}  {f:32s} {miss}{flag}")
    print(f"total {tot_p}/{tot_t} static strings present in their file")
    sys.exit(0)

if "--json" in argv:
    json.dump(rows, open(argv[argv.index("--json") + 1], "w"), indent=0)
n_str = sum(r["strings"] for r in rows)
print(f"{len(rows)} owners; {sum(r['objects'] for r in rows)} outlined objects; {n_str} strings in [String] arrays")
for r in rows:
    st = f" init {r['init'][0]} {r['init'][1]}B {r['file'] or ''}" if r["init"] else " (init dead-stripped)"
    print(f"{r['objects']:3d} obj {r['string_arrays']:3d} [String] {r['strings']:4d} strs | {r['owner'][:90]}{st}")
    if SHOW:
        for a, arr in r["arrays"][:40]:
            print(f"        {a} ({len(arr)}) {arr[:6]}{' …' if len(arr) > 6 else ''}")
