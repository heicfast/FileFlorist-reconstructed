#!/usr/bin/env python3
"""ff_fn.py — self-contained function dumper for the original File Florist arm64 binary
(restores, in committed form, the per-session `ff`/`fn`/`linemap` helper family).

Usage:
  FF_REPO=<repo> python3 -I ff_fn.py NAME_REGEX [--max N]        # list debug-map functions whose demangled name matches
  FF_REPO=<repo> python3 -I ff_fn.py @0xADDR [size] [--raw]       # dump the function containing ADDR (debug-map bounds)
  FF_REPO=<repo> python3 -I ff_fn.py --lines NAME_REGEX          # source-line evidence (#line immediates) for matching functions
  FF_REPO=<repo> python3 -I ff_fn.py --strings NAME_REGEX         # cstrings / small strings referenced by matching functions
  FF_REPO=<repo> python3 -I ff_fn.py --calls NAME_REGEX          # call targets (demangled) per matching function

Evidence layers:
  * debug map (N_OSO / N_FUN / N_GSYM / N_STSYM stabs)  -> exact function bounds + source file
  * nlist defined symbols                            -> nearest-symbol names for branch targets
  * analysis/FF_FIXUPS.json (chained fixups)          -> __stubs -> import names, __got slots -> targets
  * __cstring / __oslogstring / __swift5_reflstr / __constg_swiftt reads -> strings
  * immediates: mov/movk small strings, fmov/mov doubles, `mov w1,#line` after a file string load
"""
import os, re, sys, json, struct, bisect, collections, subprocess
import capstone

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("FF_REPO") or os.path.dirname(HERE)
AN = os.path.join(ROOT, "analysis")
BIN_DEFAULT = os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist")

class Bin:
    def __init__(self, path=BIN_DEFAULT):
        self.data = open(path, "rb").read()
        d = self.data
        ncmds = struct.unpack_from("<I", d, 16)[0]
        off = 32
        self.segs, self.sects = [], []
        symoff = nsyms = stroff = 0
        self.indoff = self.indn = 0
        self.dysymtab = None
        stubsec = None
        for _ in range(ncmds):
            cmd, cmdsize = struct.unpack_from("<II", d, off)
            if cmd == 0x19:
                name = d[off+8:off+24].split(b"\0")[0].decode()
                vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", d, off+24)
                self.segs.append((name, vmaddr, vmsize, fileoff, filesize))
                nsects = struct.unpack_from("<I", d, off+64)[0]
                so = off + 72
                for _s in range(nsects):
                    sectname = d[so:so+16].split(b"\0")[0].decode()
                    segname = d[so+16:so+32].split(b"\0")[0].decode()
                    addr, size, offset = struct.unpack_from("<QQI", d, so+32)
                    flags, r1, r2 = struct.unpack_from("<III", d, so+68)
                    self.sects.append((segname, sectname, addr, size, offset, flags, r1, r2))
                    if sectname == "__stubs" and segname == "__TEXT":
                        stubsec = (addr, size, r1)
                    so += 80
            elif cmd == 0x2:
                symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", d, off+8)
            elif cmd == 0xb:   # LC_DYSYMTAB
                self.dysymtab = struct.unpack_from("<" + "I" * 18, d, off + 8)
            off += cmdsize
        self.symoff, self.nsyms, self.stroff = symoff, nsyms, stroff
        self.syms = []          # defined, address-sorted: (addr, name)
        self.nlist = []
        for i in range(nsyms):
            e = symoff + i * 16
            n_strx, n_type, n_sect, n_desc, n_value = struct.unpack_from("<IBBHQ", d, e)
            end = d.find(b"\0", stroff + n_strx)
            name = d[stroff+n_strx:end].decode("utf8", "replace")
            self.nlist.append((n_type, n_sect, n_desc, n_value, name))
            if n_value and (n_type & 0x0e) and not (n_type & 0xe0):
                self.syms.append((n_value, name))
        self.syms.sort()
        self.addrs = [a for a, _ in self.syms]
        # __stubs (adrp/ldr/br) -> the GOT slot each one reads; resolved below through the fixups table
        self.stub_slots = {}
        md0 = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
        for segname, sectname, addr, size, offset, flags, r1, r2 in self.sects:
            if sectname == "__stubs":
                for i in range(size // 12):
                    page = slot = None
                    for ins in md0.disasm(d[offset + i * 12: offset + i * 12 + 12], addr + i * 12):
                        if ins.mnemonic == "adrp":
                            page = int(ins.op_str.split(", ")[1].replace("#", ""), 16)
                        elif ins.mnemonic == "ldr":
                            slot = page + (int(ins.op_str.split("#")[1].rstrip("]"), 16) if "#" in ins.op_str else 0)
                    if slot is not None:
                        self.stub_slots[addr + i * 12] = slot
        self.sections_by_name = {s[1]: s for s in self.sects}
        self.fixups = {"got": {}, "rebase": {}}
        try:
            fx = json.load(open(os.path.join(AN, "FF_FIXUPS.json")))
            self.fixups["got"] = {int(k): v for k, v in fx.get("got", {}).items()}
            self.fixups["rebase"] = {int(k): v for k, v in fx.get("rebase", {}).items()}
        except Exception:
            pass
        self.stub_names = {}
        for sa, slot in self.stub_slots.items():
            if slot in self.fixups["got"]:
                self.stub_names[sa] = self.fixups["got"][slot] + " [stub]"
            elif slot in self.fixups["rebase"]:
                t = self.fixups["rebase"][slot]
                sy = self.sym(t)
                self.stub_names[sa] = f"0x{t:x}" + (f" {sy[1]}" if sy else "") + " [stub]"

    def vm2off(self, a):
        for name, vmaddr, vmsize, fileoff, filesize in self.segs:
            if vmaddr <= a < vmaddr + vmsize:
                if a - vmaddr >= filesize:
                    return None           # zerofill (__bss/__common): no file bytes
                o = fileoff + (a - vmaddr)
                return o if o < len(self.data) else None
        return None

    def section_of(self, a):
        for segname, sectname, addr, size, offset, flags, r1, r2 in self.sects:
            if addr <= a < addr + size:
                return (segname, sectname)
        return None

    def sym(self, a):
        i = bisect.bisect_right(self.addrs, a) - 1
        if i < 0:
            return None
        sa, sn = self.syms[i]
        if a - sa > 0x40000:
            return None
        return (sa, sn, a - sa)

    def cstr(self, a, maxlen=300):
        o = self.vm2off(a)
        if o is None:
            return None
        sec = self.section_of(a)
        if not sec or sec[1] not in ("__cstring", "__oslogstring", "__swift5_reflstr", "__constg_swiftt", "__const", "__ustring", "__objc_methname", "__objc_classname"):
            return None
        end = self.data.find(b"\0", o, o + maxlen)
        if end < 0:
            return None
        s = self.data[o:end]
        if not s:
            return None
        if s.startswith(b"_$s"):
            return s.decode("latin-1")      # symbolic mangled names carry \x01/\x02 reference bytes
        try:
            t = s.decode("utf8")
        except UnicodeDecodeError:
            return None
        if all(32 <= ord(c) < 127 or c in "\t\n" for c in t):
            return t
        return None

    def _load_fixup_imports(self):
        """LC_DYLD_CHAINED_FIXUPS: import entries -> symbol names, so __got binds resolve to names."""
        d = self.data
        ncmds = struct.unpack_from("<I", d, 16)[0]
        off = 32
        self.fx_imports = []
        self.fx_got_bind = {}
        self.fx_got_rebase = {}
        for _ in range(ncmds):
            cmd, cmdsize = struct.unpack_from("<II", d, off)
            if cmd == 0x80000034:
                do, ds = struct.unpack_from("<II", d, off + 8)
                ver, starts_off, imports_off, symbols_off, imports_cnt, imports_format, symbols_format = struct.unpack_from("<7I", d, do)
                def name_of(idx):
                    if not 0 <= idx < imports_cnt:     # a slot misread as a bind: no such import
                        return None
                    if imports_format == 1:
                        e = struct.unpack_from("<I", d, do + imports_off + idx * 4)[0]; no = e >> 9
                    elif imports_format == 2:
                        e = struct.unpack_from("<I", d, do + imports_off + idx * 4)[0]; no = e >> 16
                    else:
                        e = struct.unpack_from("<H", d, do + imports_off + idx * 2)[0]; no = e >> 16
                    so = do + symbols_off + no
                    end = d.find(b"\0", so)
                    return d[so:end].decode("latin-1")
                # walk every segment's pages: decode each chain, record binds (bind=1) by slot address
                segs_off = do + starts_off
                seg_count = struct.unpack_from("<I", d, segs_off)[0]
                for si in range(seg_count):
                    offi, size = struct.unpack_from("<II", d, segs_off + 4 + si * 8)
                    if not size:
                        continue
                    p = do + offi
                    page_size, ptr_format = struct.unpack_from("<HH", d, p)
                    n_pages = (size - 4) // 4 - 1
                    page_starts = struct.unpack_from("<" + "I" * n_pages, d, p + 4)
                    seg = [sg for sg in self.segs][si]
                    vmaddr = seg[1]
                    for pg, ps in enumerate(page_starts):
                        if ps == 0xFFFFFFFF:
                            continue
                        slot = vmaddr + (pg + 1) * page_size - page_size + ps * 4  # page-relative offset in 4-byte units
                        # NB: page_starts are offsets from the page's start... actually from the page start in 4-byte units
                        slot = vmaddr + pg * page_size + ps * 4
                        while True:
                            so = self.vm2off(slot)
                            if so is None:
                                break
                            raw = struct.unpack_from("<Q", d, so)[0]
                            nxt = (raw >> 51) & 0xFFF
                            is_bind = raw >> 63
                            if is_bind:
                                ordinal24 = raw & 0xFFFFFF
                                addend = (raw >> 24) & 0xFF
                                self.fx_got_bind[slot] = (ordinal24, addend)
                            elif (raw >> 62) & 1 or (raw & 0xFFFFFFFFF) >= 0x100000000:
                                tgt = raw & 0xFFFFFFFFF
                                if not (raw >> 62) & 1:          # PTR_64: target is vmaddr; OFFSET: relative to base 0? (heuristic: both give in-image addresses)
                                    tgt = (raw & 0xFFFFFFFFF) if (raw & 0xFFFFFFFFF) >= 0x100000000 else 0x100000000 + (raw & 0xFFFFFFFFF)
                                self.fx_got_rebase.setdefault(slot, tgt)
                            if nxt == 0:
                                break
                            slot += nxt * 4
            off += cmdsize
        self.fx_name_of = name_of

    def slot_name(self, slot):
        """A __got/__const slot -> the imported symbol's mangled name (via chained-fixup binds) or rebased target."""
        if not hasattr(self, "fx_got_bind"):
            self._load_fixup_imports()
        if slot in self.fixups["got"]:
            return self.fixups["got"][slot]
        if slot in self.fx_got_bind:
            ordinal, addend = self.fx_got_bind[slot]
            nm = self.fx_name_of(ordinal)
            return nm
        if slot in self.fixups["rebase"]:
            t = self.fixups["rebase"][slot]
            sy = self.sym(t)
            return sy[1] if sy and sy[2] == 0 else hex(t)
        if slot in getattr(self, "fx_got_rebase", {}):
            t = self.fx_got_rebase[slot]
            sy = self.sym(t)
            return sy[1] if sy and sy[2] == 0 else hex(t)
        return None

    def mangled_name_ref(self, a):
        """A 'mangled name ref' ({int32 rel -> name, uint32 flags}) as passed to swift_instantiateConcreteType*."""
        o = self.vm2off(a)
        if o is None:
            return None
        rel = struct.unpack_from("<i", self.data, o)[0]
        t = a + rel
        so = self.vm2off(t)
        if so is None:
            return None
        # symbolic refs (\x01/\x02 + 4 raw bytes) may embed NULs: scan structurally
        i = 0
        raw = self.data
        while so + i < len(raw):
            c = raw[so + i]
            if c in (1, 2) or c == 0x1b or c == 0x1c:   # \x1b = protocol descriptor ref, \x1c = indirect field descriptor
                i += 5
            elif c == 0:
                break
            else:
                i += 1
        s = raw[so:so + i]
        if not (s.startswith(b"_$s") or s[:1] in (b"\x01", b"\x02", b"\x1b", b"\x1c")):
            return None
        self._mangled_name_addr = t
        return s.decode("latin-1")

    def exact_sym(self, a):
        j = bisect.bisect_left(self.addrs, a)
        if j < len(self.syms) and self.syms[j][0] == a:
            return self.syms[j][1]
        return None

    def pointer(self, a):
        """8-byte pointer at address a: resolved through fixups when it is a GOT/rebase slot;
        a zerofill global resolves to its own symbol."""
        if a in self.fixups["got"]:
            return self.fixups["got"][a]
        if a in self.fixups["rebase"]:
            t = self.fixups["rebase"][a]
            s = self.sym(t)
            return f"0x{t:x}" + (f" ({s[1]})" if s else "")
        o = self.vm2off(a)
        if o is None:
            ex = self.exact_sym(a)
            if ex:
                d = self.cache.get(ex, ex)
                return d if d != ex else ex
            return None
        raw = struct.unpack_from("<Q", self.data, o)[0]
        if raw >> 63 or (raw >> 62) & 1:          # chained fixup in the raw slot: resolve through the decoder
            if not hasattr(self, "fx_got_bind"):
                self._load_fixup_imports()
            if a in self.fx_got_bind:
                ordinal, addend = self.fx_got_bind[a]
                try:
                    nm = self.fx_name_of(ordinal)
                except Exception:          # malformed entry: report the raw slot instead of stopping the dump
                    nm = None
                if not nm:
                    return raw
                return self.swift_demangle_name(nm)
            if a in getattr(self, "fx_got_rebase", {}):
                t = self.fx_got_rebase[a]
                s = self.sym(t)
                return f"0x{t:x}" + (f" ({s[1]})" if s else "")
        if 0x100000000 <= raw < 0x101000000:
            s = self.sym(raw)
            return f"0x{raw:x}" + (f" ({s[1]})" if s else "")
        return raw

    def swift_demangle_name(self, m):
        if not m or not (m.startswith("_$s") or m[:1] in ("\x01", "\x02", "\x1b", "\x1c")):
            return m
        r = resolve_mangled(self, m)
        if "\x01" in r or "\x02" in r or "\x1b" in r or "\x1c" in r:
            return r
        d = swift_demangle(r)
        if d != r:
            return d
        # embedded symbolic names defeat the demangler: try with the embedded _$s prefixes stripped (text form)
        d2 = swift_demangle(r.replace("_$s", "", 1) if r.count("_$s") == 1 else r.replace("_$s", ""))
        return d2 if d2 != r.replace("_$s", "") else r

_DEM_BIN = os.environ.get("FF_SWIFT_DEMANGLE") or next(
    (d for d in ("/home/z/tools/swift-6.0.3-RELEASE-ubuntu22.04/usr/bin/swift-demangle",
                 "/tmp/swift-full/usr/bin/swift-demangle", "/tmp/tc/usr/bin/swift-demangle",
                 "/usr/bin/swift-demangle") if os.path.exists(d)),
    "/home/z/tools/swift-6.0.3-RELEASE-ubuntu22.04/usr/bin/swift-demangle")
_dem_cache = {}
def swift_demangle(m):
    """Demangle a Swift symbol with the real swift-demangle (cached); returns m unchanged on failure.
    Names still carrying symbolic references are resolved to text first (needs the binary: use Bin.swift_demangle_name)."""
    if m in _dem_cache:
        return _dem_cache[m]
    if "\x01" in m or "\x02" in m or "\x1b" in m or "\x1c" in m:
        return m          # unresolved symbolic refs: caller should resolve first (Bin.swift_demangle_name)
    r = m
    try:
        if os.path.exists(_DEM_BIN) and m.startswith("_$s"):
            raw = m.encode("latin-1") + b"\n"
            out = subprocess.run([_DEM_BIN, "--compact"], input=raw, capture_output=True, timeout=10).stdout.decode("utf8", "replace").strip()
            if out and out != m:
                r = out
    except Exception:
        pass
    _dem_cache[m] = r
    return r

def resolve_mangled(b, m, _depth=0):
    """Resolve symbolic references (\x01 indirect / \x02 direct + int32 rel) in a mangled name
    to the target's own mangled name (from the exact symbol at that address)."""
    if _depth > 6 or not m:
        return m
    out = []
    i = 0
    base = getattr(b, "_mangled_name_addr", 0)
    while i < len(m):
        c = m[i]
        if c in "\x01\x02\x1b\x1c" and i + 5 <= len(m) and base:
            rel = struct.unpack_from("<i", m[i + 1:i + 5].encode("latin-1"))[0]
            t = base + i + 1 + rel
            sym = None
            j = bisect.bisect_left(b.addrs, t)
            if j < len(b.syms) and b.syms[j][0] == t:          # exact local symbol (descriptor / nominal type)
                sym = b.syms[j][1]
            if sym is None:
                sym = b.slot_name(t)                           # GOT bind (import) -> imported descriptor symbol
            if sym is None and c in "\x01\x1c":              # indirect: slot holds a (rebased) pointer
                po = b.vm2off(t)
                if po is None:
                    out.append(m[i:]); break
                t2 = struct.unpack_from("<Q", b.data, po)[0]
                if 0x100000000 <= t2 < 0x101000000:
                    j = bisect.bisect_left(b.addrs, t2)
                    if j < len(b.syms) and b.syms[j][0] == t2:
                        sym = b.syms[j][1]
            if sym is None:
                sy = b.sym(t)
                sym = sy[1] if sy and sy[2] == 0 else None
            if sym is None:
                out.append(f"<0x{t:x}>"); i += 5; continue
            # descriptor/witness-table/metadata-accessor suffixes -> the bare type mangling
            core = sym
            for suf in ("WL", "WP", "Wp", "Ma", "Mn", "Mu", "Ml", "ML", "MR", "N", "n", "TL_", "TL"):
                if core.endswith(suf) and len(core) - len(suf) >= 3 and core[-len(suf)-1].isalpha():
                    core = core[:-len(suf)]
                    break
            out.append(resolve_mangled(b, core, _depth + 1))
            i += 5
        else:
            out.append(c); i += 1
    return "".join(out)

def demangle_name(b, name):
    d = b.cache.get(name)
    if d is not None:
        return d
    if name.startswith("_$s"):
        return name
    return name

def load_cache():
    d = {}
    p1, p2 = os.path.join(AN, "ffmain_symbols.txt"), os.path.join(AN, "ffmain_demangled.txt")
    if os.path.exists(p1) and os.path.exists(p2):
        ms = open(p1, encoding="utf8", errors="replace").read().split("\n")
        ds = open(p2, encoding="utf8", errors="replace").read().split("\n")
        for m, x in zip(ms, ds):
            if m and not m.endswith(".o") and m not in d:
                d[m] = x
    return d

def debug_map(b):
    groups = collections.OrderedDict()
    cur = None
    pending = None
    for n_type, n_sect, n_desc, n_value, name in b.nlist:
        if n_type == 0x66:
            base = os.path.basename(name)[:-2] if name.endswith(".o") else os.path.basename(name)
            mm = re.search(r"/Release/([A-Za-z]+)-[a-z]\.build/", name)
            cur = (mm.group(1) if mm else None, base)
            groups.setdefault(cur, [])
            pending = None
        elif n_type == 0x24 and name:
            pending = (n_value, name)
        elif n_type == 0x24 and not name and pending:
            a, nm = pending
            dem = b.cache.get(nm, nm)
            groups[cur].append({"addr": a, "size": n_value, "name": dem, "mangled": nm, "stab": "FUN"})
            pending = None
        elif n_type == 0x20 and name:
            groups[cur].append({"addr": n_value, "size": 0, "name": b.cache.get(name, name), "mangled": name, "stab": "GSYM"})
        elif n_type == 0x26 and name:
            groups[cur].append({"addr": n_value, "size": 0, "name": b.cache.get(name, name), "mangled": name, "stab": "STSYM"})
    return groups

def dbl(v):
    try:
        return struct.unpack("<d", struct.pack("<Q", v & 0xFFFFFFFFFFFFFFFF))[0]
    except Exception:
        return None

def dump(b, addr, size, raw=False, show_bytes=False):
    o = b.vm2off(addr)
    code = b.data[o:o+size]
    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True
    pages = {}
    got = {}
    ss_val, ss_start = {}, {}
    lines = []
    file_str = None
    last_imm = {}
    for ins in md.disasm(code, addr):
        m, ops = ins.mnemonic, ins.operands
        note = ""
        regs = [x.strip() for x in ins.op_str.split(",")]
        if m == "adrp" and len(ops) == 2:
            pages[ops[0].reg] = ops[1].imm
        elif m == "add" and len(ops) == 3 and ops[1].type == capstone.arm64.ARM64_OP_REG and ops[2].type == capstone.arm64.ARM64_OP_IMM \
                and ops[1].reg in pages:
            t = pages[ops[1].reg] + ops[2].imm
            got[ops[0].reg] = t
            s = b.cstr(t)
            if s is not None:
                note = f'  ;; "{s}"'
                if s.endswith(".swift"):
                    file_str = s
                elif s.startswith("_$s"):
                    note += " => " + re.sub(r"\s+", " ", b.swift_demangle_name(s))[:420]
                got[ops[0].reg] = None
            else:
                p = b.pointer(t)
                if p is not None and isinstance(p, str) and not p.startswith("0x"):
                    note = f"  ;; ptr -> {p}"
                elif isinstance(p, int) and 0x100000000 <= p < 0x101000000:
                    ss = b.sym(p)
                    note = f"  ;; ptr 0x{p:x}" + (f" {ss[1][:120]}" if ss else "")
                    pages[ops[0].reg] = None
        elif m == "ldr" and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_MEM and ops[1].mem.base in pages and pages[ops[1].mem.base] is not None:
            t = pages[ops[1].mem.base] + ops[1].mem.disp
            p = b.pointer(t)
            if p is None or (isinstance(p, int) and not (0x100000000 <= p < 0x101000000)):
                ex = b.exact_sym(t)
                if ex:
                    p = b.cache.get(ex, ex)
            if p is not None:
                if isinstance(p, str):
                    if p.startswith("0x"):
                        s = b.sym(int(p.split()[0], 16))
                        note = f"  ;; [0x{t:x}] = {p}" + (f" {s[1][:140]}" if s else "")
                        # carry the resolved target for the next ldr (code inside stub)
                        try:
                            pages[ops[0].reg] = int(p.split()[0], 16)
                        except ValueError:
                            pass
                    else:
                        note = f"  ;; [0x{t:x}] = {p}"
                elif isinstance(p, int):
                    note = f"  ;; raw 0x{p:x} dbl={dbl(p)}"
        elif m in ("mov", "movz") and len(ops) == 2 and ops[1].type == capstone.arm64.ARM64_OP_IMM and ops[0].type == capstone.arm64.ARM64_OP_REG:
            r = ops[0].reg
            ss_val[r] = ops[1].imm & 0xFFFFFFFFFFFFFFFF
            ss_start[r] = ins.address
            last_imm[r] = ops[1].imm
            if ins.reg_name(r).startswith("d"):
                v = dbl(ops[1].imm)
                if v is not None and abs(v) < 1e7:
                    note = f"  ;; dbl {v!r}"
            elif ops[1].imm >= 0x4000000000000000 and ops[1].imm < 0x4400000000000000:
                v = dbl(ops[1].imm)
                if v is not None and 1e-6 < abs(v) < 1e7:
                    note = f"  ;; dbl-bits {ops[1].imm:#x} = {v!r}"
            elif file_str is not None and ins.reg_name(r) in ("w1", "x1") and ops[1].imm == len(file_str):
                # _swift_task_reportUnexpectedExecutor(file: StaticString, line:) — the
                # StaticString is (ptr, utf8CodeUnitCount, isASCII): w1 is the FILENAME
                # LENGTH ("Tidy/Pond.swift" = 15), the line number rides in w3 (session 40)
                note = f"  ;; filelen {ops[1].imm} (== len({file_str}); line is in w3)"
            elif file_str is not None and ins.reg_name(r) in ("w1", "x1"):
                note = f"  ;; LINE {ops[1].imm} in {file_str}"
            elif file_str is not None and ins.reg_name(r) in ("w3", "x3") and ops[1].imm < 0x2000:
                if len(file_str) in (v for v in last_imm.values() if isinstance(v, int)):
                    note = f"  ;; LINE {ops[1].imm} in {file_str} (reportUnexpectedExecutor)"
                else:
                    note = f"  ;; arg3 {ops[1].imm}"
        elif m == "movk" and ops[0].type == capstone.arm64.ARM64_OP_REG and ops[1].type == capstone.arm64.ARM64_OP_IMM:
            r = ops[0].reg
            if r in ss_val:
                sh = ops[2].imm if len(ops) == 3 else (ops[1].shift.value if ops[1].shift.type != 0 else 0)
                ss_val[r] = (ss_val[r] & ~(0xFFFF << sh)) | ((ops[1].imm & 0xFFFF) << sh)
        elif m == "stp" and len(ops) == 3 and ops[0].type == capstone.arm64.ARM64_OP_REG and ops[1].type == capstone.arm64.ARM64_OP_REG:
            ra, rb = ops[0].reg, ops[1].reg
            if ra in ss_val and rb in ss_val:
                disc = (ss_val[rb] >> 56) & 0xFF
                if 0xE1 <= disc <= 0xEF:
                    n = disc - 0xE0
                    rawb = ss_val[ra].to_bytes(8, "little") + (ss_val[rb] & ((1 << 56) - 1)).to_bytes(7, "little")
                    try:
                        s = rawb[:n].decode("utf8")
                        if s.isprintable():
                            note = f'  ;; smallstr "{s}"'
                    except UnicodeDecodeError:
                        pass
                    ss_val.pop(ra, None); ss_val.pop(rb, None)
        elif m in ("bl", "b") and ops and ops[0].type == capstone.arm64.ARM64_OP_IMM:
            t = ops[0].imm
            if t in b.stub_names:
                note = f"  -> {b.stub_names[t]}"
                if "instantiateConcreteTypeFromMangled" in b.stub_names[t] or "swift_getTypeByMangledNameInContext" in b.stub_names[t]:
                    x1 = "x1"
                    tgt = got.get(capstone.arm64.ARM64_REG_X1)
                    nm = b.mangled_name_ref(tgt) if tgt else None
                    if nm:
                        note += "\n      ;; type " + re.sub(r"\s+", " ", swift_demangle(resolve_mangled(b, nm)))[:600]
            else:
                s = b.sym(t)
                if s:
                    dem = b.cache.get(s[1], s[1])
                    nm = dem if dem != s[1] else s[1]
                    note = f"  -> {nm[:200]}" + (f" (+{s[2]})" if s[2] else "")
                    if "instantiateConcreteType" in nm or "swift_getTypeByMangledNameInContext" in nm:
                        tgt = got.get(capstone.arm64.ARM64_REG_X1)
                        mn = b.mangled_name_ref(tgt) if tgt else None
                        if mn:
                            note += "\n      ;; type " + re.sub(r"\s+", " ", b.swift_demangle_name(mn))[:1400]
        elif m == "blr" and ops[0].type == capstone.arm64.ARM64_OP_REG and ops[0].reg in got and got[ops[0].reg]:
            note = f"  -> via GOT {got[ops[0].reg]}"
        elif m == "cbz" or m == "cbnz" or m in ("b.eq", "b.ne", "b.hs", "b.lo", "b.gt", "b.le", "b.ge", "b.lt", "b.hi", "b.ls", "tbnz", "tbz"):
            if ops and ops[-1].type == capstone.arm64.ARM64_OP_IMM:
                note = f"  -> +{ops[-1].imm - addr}"
        elif m in ("fmov", "fmovz", "scvtf", "ucvtf", "fcvtzd", "fcvtzu") :
            for op in ops:
                if op.type == capstone.arm64.ARM64_OP_IMM:
                    v = dbl(op.imm)
                    if v is not None and abs(v) < 1e7:
                        note = f"  ;; dbl {v!r}"
                    elif op.imm < 0x100000:
                        note = f"  ;; int {op.imm}"
        if note and "smallstr" in note:
            pass
        lines.append(f"0x{ins.address:x}: {ins.mnemonic:8s} {ins.op_str}{note}")
    return "\n".join(lines)

def keypath(b, a):
    """Decode a Swift key-path descriptor: root typeref, +28 -> the property's getter function
    (exact local symbol, or a GOT bind imported descriptor's accessor name)."""
    o = b.vm2off(a)
    if o is None:
        return f"0x{a:x}: unmapped"
    root = b.exact_sym(a + 8 + struct.unpack_from("<i", b.data, o + 8)[0]) or hex(a + 8 + struct.unpack_from("<i", b.data, o + 8)[0])
    val = b.exact_sym(a + 12 + struct.unpack_from("<i", b.data, o + 12)[0]) or ""
    t = a + 28 + struct.unpack_from("<i", b.data, o + 28)[0]
    s = b.sym(t)
    name = s[1] if s and s[2] == 0 else None
    if name is None:
        sn = b.slot_name(t)
        name = sn if sn else None
    dem = swift_demangle(resolve_mangled(b, name)) if name else "?"
    valname = swift_demangle(val) if val.startswith("_$s") else (val or "")
    rootname = swift_demangle(root) if root.startswith("_$s") else root
    return f"0x{a:x}: root={rootname[:60]} value={valname[:60]} property={dem[:140]}"

def main():
    argv = [a for a in sys.argv[1:]]
    if not argv:
        print(__doc__); return
    b = Bin(BIN_DEFAULT)
    b.cache = load_cache()
    if argv[0] == "--kp":
        for x in argv[1:]:
            print(keypath(b, int(x, 16)))
        return
    groups = debug_map(b)
    allfns = []
    for (mod, base), lst in groups.items():
        for f in lst:
            f["file"] = f"{mod}/{base}"
            allfns.append(f)
    mode = "dump"
    if argv[0] in ("--lines", "--strings", "--calls", "--list", "--files"):
        mode = argv[0][2:]; argv = argv[1:]
    if argv and argv[0] == "--offsets":
        # stored-property offsets of an @Observable class: each macro getter loads its "direct field
        # offset" global through a GOT slot (rebased); read that global's value.
        typ = argv[1]
        pat = re.compile(r"^" + re.escape(typ) + r"\.[A-Za-z_][A-Za-z0-9_]*\.getter : ")
        rows = []
        for f in allfns:
            if f["stab"] != "FUN" or not pat.match(f["name"]):
                continue
            name = f["name"].split(".getter")[0].split(".")[-1]
            text = dump(b, f["addr"], f["size"])
            off = None
            for m in re.finditer(r"ldr +x\d+, \[x\d+, #(0x[0-9a-f]+)\] +;; \[0x([0-9a-f]+)\] = ", text):
                slot = int(m.group(2), 16)
                tgt = b.fixups["rebase"].get(slot)
                if tgt and b.vm2off(tgt) is not None:
                    val = struct.unpack_from("<q", b.data, b.vm2off(tgt))[0]
                    if 0x10 <= val < 0x400:
                        off = val
                        break
            if off is None:
                m = re.search(r"(?:ldr|ldrb|ldrsw|ldrh|ldur) +[xw]\d+, \[x(?:20|21|19|22), #(0x[0-9a-f]+)\]", text)
                if not m:
                    m = re.search(r"add +x0, x(?:20|21|19|22), #(0x[0-9a-f]+)", text)
                off = int(m.group(1), 16) if m else -1
            rows.append((off, name))
        for off, name in sorted(rows):
            print(f"  +0x{off:x} {name}" if off >= 0 else f"  ? {name}")
        return
    if mode == "files":
        for (mod, base), lst in groups.items():
            n = sum(1 for f in lst if f["stab"] == "FUN")
            print(f"{mod}/{base}: {n} functions, {len(lst)} symbols")
        return
    if argv[0].startswith("@"):
        addr = int(argv[0][1:], 16)
        if "--raw" in argv:
            size = int(argv[1], 0) if len(argv) > 1 and not argv[1].startswith("--") else 128
            print(f"== raw 0x{addr:x} (+{size:#x})")
            off = b.vm2off(addr)
            if off is None:
                print("   (zerofill / not file-backed)"); return
            d = b.data[off:off + size]
            for i in range(0, len(d) - 7, 8):
                q = struct.unpack_from("<Q", d, i)[0]
                w0, w1 = struct.unpack_from("<ii", d, i)
                s = b.sym(q) if 0x100000000 <= q < 0x102000000 else None
                rel = addr + i + 8 + w0
                s2 = b.sym(rel) if 0x100000000 <= rel < 0x102000000 else None
                print(f"   +{i:#05x} {q:#018x}  i32[{w0}, {w1}]"
                      + (f"  ptr-> {s[1][:100]}" if s else "") + (f"  rel0-> {s2[1][:100]}" if s2 else ""))
            return
        fn = None
        for f in allfns:
            if f["stab"] == "FUN" and f["addr"] <= addr < f["addr"] + max(f["size"], 4):
                fn = f; break
        if fn is None:
            s = b.sym(addr)
            size = int(argv[1], 0) if len(argv) > 1 else 128
            print(f"== (no debug-map function at 0x{addr:x}; nearest {s[1] if s else None})")
            print(dump(b, addr, size)); return
        size = int(argv[1], 0) if len(argv) > 1 and not argv[1].startswith("--") else fn["size"]
        print(f"== {fn['file']}  0x{fn['addr']:x} size {fn['size']}\n   {fn['name']}")
        print(dump(b, fn["addr"], size)); return
    pat = re.compile(argv[0])
    mx = 40
    if "--max" in argv:
        mx = int(argv[argv.index("--max") + 1])
    sel = [f for f in allfns if f["stab"] == "FUN" and pat.search(f["name"])][:mx]
    if mode == "list":
        for f in sel:
            print(f"0x{f['addr']:x} {f['size']:6d} {f['file']:26s} {f['name'][:220]}")
        print(f"[{len(sel)} functions]")
    elif mode == "lines":
        for f in sel:
            text = dump(b, f["addr"], f["size"])
            ls = sorted(set(int(x) for x in re.findall(r";; LINE (\d+) in", text)), key=int)
            a3 = sorted(set(int(x) for x in re.findall(r";; arg3 (\d+)", text)))
            fs = sorted(set(re.findall(r";; \"([^\"]+\.swift)\"", text)))
            print(f"0x{f['addr']:x} {f['size']:6d} {f['file']:26s} {f['name'][:150]}\n      files={fs} lines={ls} arg3={a3}")
    elif mode == "strings":
        seen = collections.OrderedDict()
        for f in sel:
            text = dump(b, f["addr"], f["size"])
            for s in re.findall(r';; "(.*)"$', text, re.M):
                seen.setdefault(s, []).append(f["name"][:90])
            for s in re.findall(r';; smallstr "(.*)"$', text, re.M):
                seen.setdefault("small:" + s, []).append(f["name"][:90])
        for s, fs in seen.items():
            print(f"{s!r:70s} <- {fs[0]}" + (f" (+{len(fs)-1})" if len(fs) > 1 else ""))
    elif mode == "calls":
        for f in sel:
            text = dump(b, f["addr"], f["size"])
            calls = [c.strip() for c in re.findall(r"(?:->|-> via GOT) (.*)$", text, re.M)]
            print(f"== 0x{f['addr']:x} {f['size']:6d} {f['name'][:160]}")
            for c in calls:
                print(f"      {c[:200]}")
    else:
        for f in sel:
            print(f"== {f['file']}  0x{f['addr']:x} size {f['size']}\n   {f['name']}")
            print(dump(b, f["addr"], f["size"]))

if __name__ == "__main__":
    main()
