#!/usr/bin/env python3
"""Per-function inventory for the original File Florist Mach-O (arm64).

Usage:
  FF_REPO=<repo> python3 -I scripts/fffn.py <query> [more queries...] [--dis] [--all] [--max N] [--calls] [--strings]

<query> is a demangled-name substring, a mangled-name substring, or 0xADDR.
For every matching function (the first unless --all) this prints
  * the function's bounds and demangled name
  * every string the function references, in address order:
      - C strings (adrp+add into __cstring / __oslogstring / __objc_methname …)
      - Swift small strings inlined as mov/movk/orr immediates (<= 15 bytes)
  * with --calls, every bl/b target (demangled; stub imports resolved through
    the GOT's chained-fixup bindings)
  * with --dis, the fully annotated disassembly
Symbols: analysis/ffmain_symbols.txt + ffmain_demangled.txt (line-aligned).
"""
import sys, os, struct, bisect, re
import capstone, lief

REPO = os.environ.get("FF_REPO", os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
BIN = os.path.join(REPO, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist")
SYM = os.path.join(REPO, "analysis/ffmain_symbols.txt")
DEM = os.path.join(REPO, "analysis/ffmain_demangled.txt")

_cache = {}


def load():
    if "d" in _cache:
        return _cache["d"]
    data = open(BIN, "rb").read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    segs, sects = [], []
    symoff = nsyms = stroff = strsize = 0
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == 0x19:
            name = data[off + 8:off + 24].split(b"\0")[0].decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off + 24)
            segs.append((name, vmaddr, vmsize, fileoff, filesize))
            nsects = struct.unpack_from("<I", data, off + 64)[0]
            for s in range(nsects):
                so = off + 72 + s * 80
                sn = data[so:so + 16].split(b"\0")[0].decode()
                addr, size, offset = struct.unpack_from("<QQI", data, so + 32)
                sects.append((name, sn, addr, size, offset))
        elif cmd == 0x2:
            symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, off + 8)
        off += cmdsize
    syms = {}
    for i in range(nsyms):
        e = symoff + i * 16
        n_strx, n_type, n_sect, n_desc, n_value = struct.unpack_from("<IBBHQ", data, e)
        if n_value == 0 or (n_type & 0xE0):  # N_STAB entries carry the .o paths, not code
            continue
        nm = data[stroff + n_strx:data.index(b"\0", stroff + n_strx)].decode("utf-8", "replace")
        if nm and not nm.startswith("l_"):
            syms.setdefault(n_value, nm)
    # demangle map (line aligned)
    dem = {}
    try:
        with open(SYM, encoding="utf-8", errors="replace") as f1, open(DEM, encoding="utf-8", errors="replace") as f2:
            for a, b in zip(f1, f2):
                a = a.rstrip("\n"); b = b.rstrip("\n")
                if a.startswith("_$s") and b != a:
                    dem[a] = b
    except FileNotFoundError:
        pass
    binds = {}
    try:
        b = lief.MachO.parse(BIN).at(0)
        for x in b.bindings:
            binds[x.address] = (x.symbol.name if x.has_symbol else "?", x.addend)
    except Exception as e:
        print("lief bindings failed:", e, file=sys.stderr)
    # stubs: __stubs entries -> GOT slot -> import
    stubmap = {}
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    for seg, sn, addr, size, offset in sects:
        if sn == "__stubs":
            for i in range(0, size, 12):
                a = addr + i
                code = data[offset + i:offset + i + 12]
                page = got = None
                for ins in md.disasm(code, a):
                    if ins.mnemonic == "adrp":
                        page = int(ins.op_str.split(", ")[1].lstrip("#"), 16)
                    elif ins.mnemonic == "ldr" and page is not None:
                        m = re.search(r"\[x(\d+)(?:, #0x([0-9a-f]+))?\]", ins.op_str)
                        if m:
                            got = page + int(m.group(2), 16) if m.group(2) else page
                if got is not None:
                    stubmap[a] = binds.get(got, (None, 0))[0]
    # objc stubs (__objc_stubs): 32 bytes each: adrp x1,selref@page; ldr x1,[x1,selref@pageoff]; adrp x16,got; ldr x16,[x16,_objc_msgSend@got]; br x16
    selrefs = [sc for sc in sects if sc[1] == "__objc_selrefs"]
    objcstub = {}
    if selrefs:
        saddr, ssize, soff = selrefs[0][2], selrefs[0][3], selrefs[0][4]
        for seg, sn, addr, size, offset in sects:
            if sn == "__objc_stubs":
                for i in range(0, size, 32):
                    a = addr + i
                    code = data[offset + i:offset + i + 32]
                    page = None
                    for ins in md.disasm(code, a):
                        if ins.mnemonic == "adrp":
                            page = int(ins.op_str.split(", ")[1].lstrip("#"), 16)
                        elif ins.mnemonic == "ldr" and page is not None:
                            m = re.search(r"\[x(\d+)(?:, #0x([0-9a-f]+))?\]", ins.op_str)
                            if m:
                                g = page + int(m.group(2), 16) if m.group(2) else page
                                if saddr <= g < saddr + ssize:
                                    raw = struct.unpack_from("<Q", data, soff + (g - saddr))[0]
                                    t = raw & ((1 << 36) - 1)
                                    sel = cstr_at(data, segs, t) if t else None
                                    if sel:
                                        objcstub[a] = sel
                            break
    _cache["d"] = (data, segs, sects, syms, dem, binds, stubmap, objcstub, md)
    return _cache["d"]


def vm2off(segs, vm):
    for nm, va, vsz, fo, fsz in segs:
        if va <= vm < va + vsz:
            o = fo + (vm - va)
            return (o if o < fo + fsz else None), nm
    return None, None


def sect_of(sects, vm):
    best = None
    for seg, sn, addr, size, offset in sects:
        if addr <= vm < addr + size:
            return f"{seg},{sn}"
    return None


def cstr_at(data, segs, vm, maxlen=400):
    off, seg = vm2off(segs, vm)
    if off is None:
        return None
    end = data.find(b"\0", off, off + maxlen)
    if end < 0 or end == off:
        return None
    s = data[off:end]
    try:
        t = s.decode("utf-8")
    except UnicodeDecodeError:
        return None
    if all(c.isprintable() or c in "\n\t" for c in t):
        return t
    return None


def demangle(dem, nm):
    if not nm:
        return "?"
    if nm.startswith("_$s") or nm.startswith("_$s"):
        return dem.get(nm, nm)
    return nm


PRINT = set(range(0x20, 0x7F)) | {0xC2, 0xE2, 0x80, 0x99, 0x98, 0x9C, 0xA6, 0xA0, 0x9D, 0x94}


def small_str(v):
    """Is a 64-bit immediate a Swift small-string half?  Return printable text or None."""
    bs = v.to_bytes(8, "little")
    txt = bs.rstrip(b"\0")
    if not txt:
        return None
    try:
        t = txt.decode("utf-8")
    except UnicodeDecodeError:
        return None
    if all(c.isprintable() for c in t):
        return t
    return None


def fmt_name(nm, dem):
    d = demangle(dem, nm)
    d = re.sub(r"\s+", " ", d)
    return d


def inventory(va, nm, size, opts):
    data, segs, sects, syms, dem, binds, stubmap, objcstub, md = load()
    off, _ = vm2off(segs, va)
    code = data[off:off + size]
    svals = sorted(syms)
    out = []
    calls = []
    strs = []
    types = []
    fps = []
    regs = {}
    order = {}
    pend = {}
    last_add = {}
    tick = [0]

    def check_small(key, addr):
        """Swift small string: the discriminator word's top nibble is 0xE (ASCII) or 0xA
        (non-ASCII) with the count in its low nibble; the other 7 bytes are the tail."""
        v = regs.get(key)
        if v is None or (v >> 60) < 0xA:
            return None
        ln = (v >> 56) & 0x0F
        tail = (v & 0x00FFFFFFFFFFFFFF).to_bytes(8, "little")
        if ln < 15 and any(tail[ln - 8:]):
            return None  # bytes past the count must be zero
        # partner: the register (written most recently) whose 8 bytes are printable ASCII
        cands = []
        for r, rv in regs.items():
            if r == key or (rv >> 56) >= 0xA0:
                continue
            b = rv.to_bytes(8, "little").rstrip(b"\0")
            if b and all(0x20 <= c < 0x7F for c in b):
                cands.append((order.get(r, -1), r))
        if not cands:
            return None
        partner = max(cands)[1]
        pv = regs[partner]
        full = (pv.to_bytes(8, "little") + tail)[:ln]
        try:
            t = full.decode("utf-8")
        except UnicodeDecodeError:
            return None
        if not t or not all(c.isprintable() for c in t):
            return None
        strs.append((addr, t))
        return f'small "{t}"' 
    dis_lines = []
    for ins in md.disasm(code, va):
        line = f"0x{ins.address:x}  {ins.mnemonic:<7} {ins.op_str}"
        m = ins.mnemonic
        op = ins.op_str
        note = None
        if m == "adrp":
            try:
                r, imm = op.split(", ")
                pend[r] = int(imm.lstrip("#"), 16)
            except ValueError:
                pass
            regs.pop(op.split(",")[0], None)
        elif m in ("add",) and ", #" in op:
            parts = [p.strip() for p in op.split(",")]
            if len(parts) == 3 and parts[1] in pend and parts[2].startswith("#"):
                tgt = pend[parts[1]] + int(parts[2][1:], 16)
                last_add[parts[0]] = tgt
                s = cstr_at(data, segs, tgt)
                if s is not None and sect_of(sects, tgt) and "__cstring" in sect_of(sects, tgt) or (
                        s is not None and sect_of(sects, tgt) and "methname" in sect_of(sects, tgt)):
                    note = f'"{s}"'
                    strs.append((ins.address, s))
                else:
                    sg = sect_of(sects, tgt)
                    note = f"&{sg}+{tgt:#x}"
                    # Swift String literal in __const (pointer to chars)?
                    o2, _ = vm2off(segs, tgt)
                    if o2 is not None and sg and "__const" in sg:
                        # try: first word is a cstring pointer
                        p = struct.unpack_from("<Q", data, o2)[0]
                        if 0x100000000 <= p < 0x101000000:
                            s2 = cstr_at(data, segs, p)
                            if s2:
                                note = f'String struct -> "{s2}"'
                                strs.append((ins.address, s2))
                pend.pop(parts[0], None)
            regs.pop(parts[0], None)
        elif m == "ldr" and "[" in op:
            parts = [p.strip() for p in op.split(",")]
            if len(parts) >= 2 and parts[1] in pend:
                mm = re.search(r"\[x(\d+)(?:, #0x([0-9a-f]+))?\]", op)
                if mm:
                    tgt = pend["x" + mm.group(1)] + (int(mm.group(2), 16) if mm.group(2) else 0)
                    sg = sect_of(sects, tgt)
                    if tgt in binds:
                        nm2, add = binds[tgt]
                        note = f"GOT -> {fmt_name(nm2, dem)}" + (f"+{add:#x}" if add else "")
                    elif sg and "selrefs" in sg:
                        o3, _ = vm2off(segs, tgt)
                        raw = struct.unpack_from("<Q", data, o3)[0]
                        t3 = raw & ((1 << 36) - 1)
                        s3 = cstr_at(data, segs, t3) if t3 else None
                        if s3:
                            note = f"@selector({s3})"
                            calls.append((ins.address, "objc " + s3))
                        if not opts.get("strings"):
                            calls.append((ins.address, "ref " + fmt_name(nm2, dem)))
                    elif sg:
                        note = f"&{sg}+{tgt:#x}"
        elif m == "mov" and op.startswith("x") and "#" in op:
            parts = [p.strip() for p in op.split(",")]
            try:
                v = int(parts[1].lstrip("#"), 16)
                if v >= 1 << 63:
                    v -= 1 << 64
                regs[parts[0]] = v & ((1 << 64) - 1)
                tick[0] += 1; order[parts[0]] = tick[0]
                if 0x3FF0000000000000 <= (regs[parts[0]] & ((1 << 63) - 1)) <= 0x408F400000000000 or 0x3FD0000000000000 <= (regs[parts[0]] & ((1 << 63) - 1)) < 0x3FF0000000000000:
                    dv = struct.unpack("<d", struct.pack("<Q", regs[parts[0]]))[0]
                    if dv != 1.0 or True:
                        fps.append((ins.address, dv)); note = f"fp {dv:g}"
                n2 = check_small(parts[0], ins.address)
                if n2:
                    note = n2
            except ValueError:
                regs.pop(parts[0], None)
        elif m == "mov" and op.startswith("w") and "#" in op:
            parts = [p.strip() for p in op.split(",")]
            try:
                v = int(parts[1][1:], 16)
                regs["x" + parts[0][1:]] = v
                tick[0] += 1; order["x" + parts[0][1:]] = tick[0]
            except ValueError:
                regs.pop(parts[0], None)
        elif m == "movk" and "#" in op:
            parts = [p.strip() for p in op.split(",")]
            v = int(parts[1][1:].split(",")[0], 16)
            sh = int(parts[2].split("#")[1]) if len(parts) > 2 else 0
            key = "x" + parts[0][1:] if parts[0][0] in "xw" else parts[0]
            old = regs.get(key, 0)
            regs[key] = (old & ~(0xFFFF << sh)) | (v << sh)
            tick[0] += 1; order[key] = tick[0]
            n2 = check_small(key, ins.address)
            if n2:
                note = n2
        elif m == "fmov" and op.startswith("d") and "#" in op:
            try:
                v = float(op.split(", #")[1])
                fps.append((ins.address, v)); note = f"fp {v:g}"
            except ValueError:
                pass
        elif m == "ldr" and op.startswith("d") and "[" in op:
            mm = re.search(r"\[(\w+)(?:, #0x([0-9a-f]+))?\]", op)
            if mm and mm.group(1) in pend:
                tgt = pend[mm.group(1)] + (int(mm.group(2), 16) if mm.group(2) else 0)
                o2, _ = vm2off(segs, tgt)
                if o2 is not None:
                    v = struct.unpack_from("<d", data, o2)[0]
                    fps.append((ins.address, v)); note = f"fp {v:g} (const)"
        elif m == "mov" and op.startswith("x") and "#" in op:
            pass
        elif m == "orr" and "xzr" in op and "#" in op:
            parts = [p.strip() for p in op.split(",")]
            try:
                v = int(parts[2][1:], 16)
                regs[parts[0]] = v
                if (v >> 56) in (0xE0, 0xE1):
                    note = f"smallstr len={v & 0xFF}"
            except ValueError:
                pass
        elif m in ("bl", "b") and op.startswith("#0x"):
            t = int(op[1:], 16)
            if m == "b" and va <= t < va + size:
                note = f"loc_{t:x}"
            else:
                if t in stubmap and stubmap[t]:
                    note = f"stub {stubmap[t]}"
                    calls.append((ins.address, fmt_name(stubmap[t], dem)))
                elif t in objcstub:
                    note = f"objc {objcstub[t]}"
                    calls.append((ins.address, "objc " + objcstub[t]))
                else:
                    d2 = fmt_name(syms.get(t, ""), dem)
                    note = d2[:160]
                    calls.append((ins.address, d2))
                    if "instantiateConcreteTypeFromMangledName" in d2 and "x1" in last_add:
                        types.append((ins.address, last_add["x1"]))
                        last_add.pop("x1", None)
        # register write invalidation (crude): any destination register written by other means
        if m not in ("adrp", "add", "ldr", "mov", "movk", "orr", "bl", "blr", "b", "cmp", "cbz", "cbnz", "tbz", "tbnz", "ret", "str", "stur", "stp", "b.ne", "b.eq", "b.lt", "b.gt", "b.le", "b.ge", "b.hi", "b.ls", "b.hs", "b.lo", "b.mi", "b.pl", "b.cs", "b.cc"):
            d = op.split(",")[0].strip()
            if d.startswith("x") or d.startswith("w"):
                regs.pop(d, None); regs.pop("x" + d[1:], None)
        if m in ("bl",) :
            for r in ("x0", "x1", "x2", "x3", "x4", "x5", "x6", "x7", "x8", "x9", "x10", "x11", "x12", "x13", "x14", "x15", "x16", "x17"):
                regs.pop(r, None)
        if note:
            line += f"    ; {note}"
        dis_lines.append(line)
    return strs, calls, dis_lines, types, fps


def main():
    args = sys.argv[1:]
    opts = {"dis": "--dis" in args, "all": "--all" in args, "calls": "--calls" in args,
            "strings": "--strings" in args}
    maxb = 60000
    if "--max" in args:
        maxb = int(args[args.index("--max") + 1])
    queries = [a for a in args if not a.startswith("--") and a != str(maxb)]
    data, segs, sects, syms, dem, binds, stubmap, objcstub, md = load()
    svals = sorted(syms)
    for q in queries:
        hits = []
        if q.startswith("0x"):
            qs, _, sz = q.partition(":")
            va = int(qs, 16)
            forced = int(sz, 0) if sz else None
            if va in syms:
                hits = [(va, syms[va])]
            elif forced:
                hits = [(va, "")]
            else:
                i = bisect.bisect_right(svals, va) - 1
                if i >= 0:
                    hits = [(svals[i], syms[svals[i]])]
        else:
            for a, nm in syms.items():
                d = demangle(dem, nm)
                if q in nm or q in d:
                    hits.append((a, nm))
            hits.sort()
        if not hits:
            print(f"== no match for {q!r}")
            continue
        if not opts["all"]:
            hits = hits[:1]
        for va, nm in hits:
            i = bisect.bisect_right(svals, va)
            bound = svals[i] if i < len(svals) else va + maxb
            size = min(bound - va, maxb)
            if ":" in q:
                size = int(q.split(":")[1], 0)
            d = re.sub(r"\s+", " ", demangle(dem, nm))
            print(f"== 0x{va:x} .. 0x{va+size:x} ({size} bytes)  {d[:300]}")
            strs, calls, dis, types, fps = inventory(va, nm, size, opts)
            if opts["dis"]:
                for l in dis:
                    print(l)
                continue
            print(f"   -- {len(strs)} string refs:")
            seen = set()
            for a, s in strs:
                key = (a, s)
                print(f"   0x{a:x}  {s!r}")
            if types:
                print(f"   -- {len(types)} concrete view types (in instantiate order):")
                for a, ta in types:
                    t = _resolve_typename(ta)
                    if not t:
                        print(f"   0x{a:x}  (unresolved {ta:#x})"); continue
                    if len(t) < 90:
                        print(f"   0x{a:x}  {dem1(t)}")
                    else:
                        tys, mods = summarize_type(t)
                        print(f"   0x{a:x}  mods={ [m for _, m in mods] }")
                        print(f"           types={ [x for _, x in tys] }")
                        print(f"           raw={t[:400]}{'…' if len(t) > 400 else ''}")
            if "--fp" in args:
                print(f"   -- {len(fps)} fp constants:")
                for a, v in fps:
                    print(f"   0x{a:x}  {v:g}")
            if opts["calls"]:
                print(f"   -- {len(calls)} call/ref targets:")
                for a, c in calls:
                    print(f"   0x{a:x}  {c[:200]}")



# ---------------------------------------------------------------- structure
def _resolve_typename(addr):
    """Resolve a relative mangled-type-name cache entry (x1 of the instantiate call)."""
    try:
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import ff_fn
        b = ff_fn.Bin(BIN)
        m = b.mangled_name_ref(addr)
        if not m:
            return None
        return "_$s" + ff_fn.resolve_mangled(b, m).replace("_$s", "")
    except Exception as e:
        return None


def dem1(m):
    d = os.environ.get("FF_SWIFT_DEMANGLE")
    if not d or not m.startswith("_$s"):
        return m
    import subprocess
    env = dict(os.environ)
    r = subprocess.run([d, "--compact"], input=m.encode("latin-1") + b"\n", capture_output=True, env=env, timeout=20)
    o = r.stdout.decode("utf-8", "replace").strip()
    return o if o and not o.startswith("_$s") else m


def summarize_type(t):
    """Ordered view-type names + ordered modifier chain of a mangled SwiftUI tree.
    Tokenises length-prefixed identifiers properly (n chars exactly)."""
    out_types, mods = [], []
    i = 0
    L = len(t)
    while i < L:
        if t[i].isdigit():
            j = i
            while j < L and t[j].isdigit():
                j += 1
            n = int(t[i:j]); ident = t[j:j + n]
            if n and len(ident) == n and ident[:1].isalpha():
                nxt = t[j + n:j + n + 1]
                if nxt in "VyOCMP":
                    key = ident + {"y": "<>", "V": "", "O": "", "C": "", "M": "", "P": ""}[nxt]
                    out_types.append((i, key))
                # modifier: <Type>PAAE<method>y...Qr  (extension in SwiftUI)
                if t[j + n:j + n + 4] == "PAAE":
                    k = j + n + 4
                    m2 = re.match(r"(\d+)", t[k:k + 4])
                    if m2:
                        n2 = int(m2.group(1)); meth = t[k + m2.end():k + m2.end() + n2]
                        # the base for demangling: _$s7SwiftUI4ViewPAAE<n><meth>y...Qr...F
                        end = t.find("MQy", k)
                        frag = t[i:end if end > 0 else k + 80]
                        # strip trailing generic-arg marker 'MQ' if present
                        frag = re.sub(r"MQ$", "", frag)
                        base = "_$s" + frag
                        # a method base may carry its own generic args + return type; try demangling progressively shorter prefixes
                        dm = None
                        for cut in range(len(frag), 0, -1):
                            if frag[cut - 1] not in "rRFQOyG_":
                                continue
                            cand = "_$s" + frag[:cut]
                            if cand.endswith("Q") or cand.endswith("F"):
                                d2 = dem1(cand)
                                if d2 != cand:
                                    dm = d2; break
                        mods.append((i, dm or meth))
                        i = k + m2.end() + n2
                        continue
                i = j + n
                continue
        i += 1
    return out_types, mods


if __name__ == "__main__":
    main()
