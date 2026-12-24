#!/usr/bin/env python3
"""Parse Swift reflection metadata from a Mach-O binary:
  - __swift5_types    -> type context descriptors (name, kind, module, parent)
  - __swift5_fieldmd  -> field descriptors (field names + mangled types)
  - __swift5_reflstr  -> field-name string pool
  - __swift5_proto(s) -> protocol conformances
Produces:
  analysis/ff_type_inventory.txt  (human-readable)
  analysis/FF_FIELDS.json         (structured: type -> [field names/types])

Layout (Swift ABI, validated against Swift 6.0.3 sources):
  ContextDescriptor: flags u32@0 (kind = flags & 0x1F: 16=Class,17=Struct,18=Enum,
                     0=Module,1=Extension,2=Anonymous,3=Protocol), parent rel@4, name rel@8
  TypeContextDescriptor: accessFn rel@12
  Struct: fieldDescriptor rel@16, numFields u32@20, fieldOffsetVec@24
  Enum:   fieldDescriptor rel@16, NumPayloadCasesAndFlags u32@20, NumEmptyCases u32@24
  Class:  superclassRef@16, negSize@20, posSize@24, numImmediate@28, numFields@32,
          fieldDescriptor rel@36
  FieldDescriptor: mangledTypeName rel@0, superclass rel@4, kind u16@8,
                   recordSize u16@10, numFields u32@12, records[]@16
  FieldRecord: flags u32@0, mangledType rel@4 (rel to &rec+4), fieldName rel@8
  Symbolic refs in mangled strings: 0x01 (indirect) / 0x02 (direct) + rel32,
          offset relative to the 4 bytes AFTER the tag byte.
"""
import sys, os, json, struct, subprocess
import lief

SWIFT_DEMANGLE = "/tmp/toolchain/swift-6.2-RELEASE-debian12/usr/bin/swift-demangle"
LD_LIB = "/tmp/toolchain/swift-6.2-RELEASE-debian12/usr/lib/swift/linux"
KIND = {0: "module", 1: "extension", 2: "anonymous", 3: "protocol", 4: "opaque",
        16: "class", 17: "struct", 18: "enum"}


class Bin:
    def __init__(self, path):
        fat = lief.MachO.parse(path)
        slices = [b for b in fat]
        self.b = slices[-1] if slices else None
        b = self.b
        if b is None:
            raise RuntimeError("no Mach-O slice in " + path)
        self.sections = {}
        self.ranges = []
        for s in b.sections:
            data = bytearray(s.content)
            self.sections.setdefault(s.name, (s.virtual_address, s.size, data))
            self.ranges.append((s.virtual_address, s.virtual_address + len(data), data))
        self.imagebase = 0

    def read(self, addr, n):
        for (start, end, data) in self.ranges:
            if start <= addr and addr + n <= end:
                return bytes(data[addr - start: addr - start + n])
        return None

    def cstr(self, addr, maxlen=4096):
        for (start, end, data) in self.ranges:
            if start <= addr < end:
                off = addr - start
                out = data[off:off + maxlen]
                nul = out.find(b"\0")
                return bytes(out[:nul if nul >= 0 else maxlen])
        return None


def b_sections_list(x):
    return []


def u32(data, off):
    return struct.unpack_from("<I", data, off)[0]


def u16(data, off):
    return struct.unpack_from("<H", data, off)[0]


class Parser:
    def __init__(self, path, fixups_path=None):
        self.m = Bin(path)
        self.types = {}       # addr -> dict
        self.name_by_addr = {}
        self.demangle_cache = {}
        self.fixups_path = fixups_path

    def sec(self, name):
        return self.m.sections.get(name)

    # ---- context descriptor walking ----
    def parse_context_descriptor(self, addr, depth=0):
        if addr in self.types:
            return self.types[addr]
        hdr = self.m.read(addr, 16)
        if hdr is None:
            return None
        flags = u32(hdr, 0)
        kind = flags & 0x1F
        parent_rel = struct.unpack_from("<i", hdr, 4)[0]
        name_rel = struct.unpack_from("<i", hdr, 8)[0]
        parent_addr = (addr + 4 + parent_rel) if parent_rel else 0
        name_addr = addr + 8 + name_rel
        name = self.m.cstr(name_addr)
        name = name.decode("utf-8", "replace") if name else "?"
        parent = self.parse_context_descriptor(parent_addr, depth + 1) if parent_addr and depth < 32 else None
        t = {"addr": addr, "kind": KIND.get(kind, str(kind)), "flags": flags,
             "name": name, "parent": parent}
        # field descriptor
        # NOTE: this binary (Swift 6.2-era, macOS 26 SDK) uses a UNIFIED layout:
        # struct/enum/class all have the FieldDescriptor rel ptr at +16.
        # Validated empirically across all 37 classes + all structs/enums.
        fd = None
        extra = {}
        if kind == 17:  # struct
            d = self.m.read(addr, 28)
            fd_rel = struct.unpack_from("<i", d, 16)[0]
            fd = addr + 16 + fd_rel
            extra["numFields"] = u32(d, 20)
        elif kind == 18:  # enum
            d = self.m.read(addr, 28)
            fd_rel = struct.unpack_from("<i", d, 16)[0]
            fd = addr + 16 + fd_rel
            extra["numPayloadAndFlags"] = u32(d, 20)
            extra["numEmptyCases"] = u32(d, 24)
        elif kind == 16:  # class
            d = self.m.read(addr, 20)
            fd_rel = struct.unpack_from("<i", d, 16)[0]
            fd = addr + 16 + fd_rel
        t["fieldDescriptor"] = fd
        t.update(extra)
        self.types[addr] = t
        return t

    def qualified_name(self, t):
        parts = []
        cur = t
        while cur is not None and cur["kind"] not in ("module",):
            parts.append(cur["name"])
            cur = cur["parent"]
        if cur is not None and cur["kind"] == "module":
            parts.append(cur["name"])
        return ".".join(reversed(parts))

    def module_of(self, t):
        cur = t
        while cur is not None:
            if cur["kind"] == "module":
                return cur["name"]
            cur = cur["parent"]
        return "?"

    def mangle_suffix(self, t):
        return {"struct": "V", "class": "C", "enum": "O"}.get(t["kind"], "")

    def mangled_of(self, t):
        """Build $s-style mangled name for a type from its descriptor chain."""
        chain = []
        cur = t
        while cur is not None and cur["kind"] not in ("module", "extension"):
            chain.append(cur)
            cur = cur["parent"]
        if cur is None:
            return None
        module = cur["name"]
        out = f"{len(module)}{module}"
        for c in reversed(chain):
            out += f"{len(c['name'])}{c['name']}"
        out += self.mangle_suffix(t)
        return out

    # ---- field descriptor ----
    def parse_field_descriptor(self, fd_addr):
        d = self.m.read(fd_addr, 16)
        if d is None:
            return None
        kind = u16(d, 8)
        recsize = u16(d, 10)
        num = u32(d, 12)
        recs = []
        for i in range(num):
            r = self.m.read(fd_addr + 16 + i * recsize, 12)
            if r is None:
                break
            flags = u32(r, 0)
            mrel = struct.unpack_from("<i", r, 4)[0]
            nrel = struct.unpack_from("<i", r, 8)[0]
            raddr = fd_addr + 16 + i * recsize
            mtype_addr = (raddr + 4 + mrel) if mrel else 0
            fname_addr = (raddr + 8 + nrel) if nrel else 0
            fname = self.m.cstr(fname_addr) if fname_addr else None
            fname = fname.decode("utf-8", "replace") if fname else None
            mtype = self.resolve_mangled_type(mtype_addr) if mtype_addr else None
            recs.append({"flags": flags, "name": fname, "mtype": mtype})
        return {"kind": kind, "num": num, "records": recs}

    # ---- mangled type resolution (handles symbolic refs) ----
    def resolve_mangled_type(self, addr, depth=0):
        if addr == 0:
            return None
        if depth > 8:
            return "<deep>"
        # NOTE: read RAW bytes, not cstr: symref rel32 values often contain
        # 0x00 high bytes which cstr would wrongly treat as terminators.
        raw = self.m.read(addr, 64)
        if raw is None:
            return None
        # walk bytes; substitute symbolic references
        out = bytearray()
        i = 0
        while i < len(raw):
            b = raw[i]
            if b in (0x01, 0x02):
                if i + 5 > len(raw):
                    break
                rel = struct.unpack_from("<i", raw, i + 1)[0]
                # VALIDATED: rel is relative to the rel32 field itself (addr+i+1)
                target = (addr + i + 1) + rel
                if b == 0x02:
                    # indirect: target is a GOT slot bound to an imported
                    # symbol; nominal-descriptor symbols give the type name
                    sym = self.got_symbol(target)
                    if sym:
                        out += sym.encode()
                        i += 5
                        continue
                    t2 = self.m.read(target, 8)
                    if t2 is not None:
                        ptr = struct.unpack("<Q", t2)[0]
                        if (ptr >> 61) == 0:
                            off = ptr & 0xFFFFFFFFF
                            if off:
                                target = off + self.text_base()
                    t = self.parse_context_descriptor(target)
                    if t is None:
                        out += b"<sym:?>"
                        i += 5
                        continue
                t = self.parse_context_descriptor(target)
                if t is not None:
                    m = self.mangled_of(t)
                    if m:
                        out += m.encode()
                    else:
                        out += b"<sym?>"
                else:
                    out += b"<sym:?>"
                i += 5
            elif b == 0:
                break
            else:
                out.append(b)
                i += 1
        s = bytes(out)
        if not s:
            return None
        text = s.decode("latin1")
        # demangle via tool (batch later); here just return mangled text
        return text

    def text_base(self):
        if not hasattr(self, "_tbase"):
            t = self.m.sections.get("__TEXT")
            self._tbase = t[0] if t else 0x100000000
        return self._tbase

    def got_symbol(self, va):
        """Resolve a GOT slot to its bound symbol name. Uses self.fixups_path
        if given (per-binary chained-fixups dump), else the main FF_FIXUPS.json."""
        if not hasattr(self, "_got"):
            import json as _json
            path = self.fixups_path or os.path.join(
                os.path.dirname(__file__), "..", "analysis", "FF_FIXUPS.json")
            try:
                fx = _json.load(open(path))
                self._got = {int(k): v for k, v in fx["got"].items()}
            except Exception:
                self._got = {}
        sym = self._got.get(va)
        if sym and sym.startswith("_$s") and sym.endswith("Mn"):
            # nominal type descriptor symbol -> plain mangled type name
            return sym[3:-2]
        if sym and sym.startswith("$s") and sym.endswith("Mn"):
            return sym[2:-2]
        return None

    def demangle_batch(self, texts):
        """Batch-demangle mangled type names. Fieldmd types are bare ('SSSg');
        swift-demangle requires the $s prefix. Strings with non-printable
        bytes are rejected (they would break line alignment)."""
        env = dict(os.environ, LD_LIBRARY_PATH=LD_LIB)
        uniq = []
        seen = set()
        for t in texts:
            if not t or t in seen:
                continue
            if any(ord(c) < 0x20 or ord(c) > 0x7E for c in t):
                continue  # garbage: skip
            seen.add(t)
            if t.startswith("$s"):
                uniq.append(t)
            elif t.startswith("_$s"):
                uniq.append(t[1:])
            else:
                uniq.append("$s" + t)
        uniq.sort()
        p = subprocess.run([SWIFT_DEMANGLE], input="\n".join(uniq).encode(),
                           capture_output=True, env=env)
        out = p.stdout.decode("utf-8", "replace").splitlines()
        if len(out) != len(uniq):
            # alignment broken; demangle in small chunks
            out = []
            for chunk_start in range(0, len(uniq), 256):
                chunk = uniq[chunk_start:chunk_start + 256]
                q = subprocess.run([SWIFT_DEMANGLE], input="\n".join(chunk).encode(),
                                   capture_output=True, env=env)
                co = q.stdout.decode("utf-8", "replace").splitlines()
                while len(co) < len(chunk):
                    co.append(chunk[len(co)])
                out.extend(co[:len(chunk)])
        result = {}
        for u, d in zip(uniq, out):
            result[u] = d
        return result

    # ---- main ----
    def run(self, modules_filter=None):
        sec = self.sec("__swift5_types")
        if not sec:
            print("no __swift5_types")
            return
        va, sz, data = sec
        n = sz // 4
        targets = []
        for i in range(n):
            rel = struct.unpack_from("<i", data, i * 4)[0]
            targets.append(va + i * 4 + rel)
        for target in targets:
            self.parse_context_descriptor(target)

        # also parse __swift5_fieldmd descriptors directly (some not reachable via types)
        fsec = self.sec("__swift5_fieldmd")
        fvas, fvsz, fdata = fsec
        # Build type->fields map
        result = {}
        for addr, t in list(self.types.items()):
            if t["kind"] not in ("struct", "class", "enum"):
                continue
            if modules_filter and self.module_of(t) not in modules_filter:
                continue
            fd = t.get("fieldDescriptor")
            fields = None
            if fd:
                fields = self.parse_field_descriptor(fd)
            result[addr] = {"type": t, "fields": fields}
        return result


def main():
    binpath = sys.argv[1]
    out_prefix = sys.argv[2]
    modules = set(sys.argv[3].split(",")) if len(sys.argv) > 3 else None
    fixups = sys.argv[4] if len(sys.argv) > 4 else None
    p = Parser(binpath, fixups_path=fixups)
    result = p.run(modules)

    # demangle all mangled field types in batch
    mang = set()
    for addr, entry in result.items():
        if entry["fields"]:
            for r in entry["fields"]["records"]:
                if r["mtype"]:
                    mang.add(r["mtype"])
    dem = p.demangle_batch(mang)

    def dem_of(mt):
        if not mt:
            return None
        for k in (mt, "$s" + mt, mt[1:] if mt.startswith("_$s") else None):
            if k and k in dem:
                return dem[k]
        return None

    # JSON dump
    js = {}
    for addr, entry in sorted(result.items(), key=lambda kv: p.qualified_name(kv[1]["type"])):
        t = entry["type"]
        qn = p.qualified_name(t)
        mod = p.module_of(t)
        item = {"kind": t["kind"], "module": mod, "fields": [], "cases": []}
        if entry["fields"]:
            for r in entry["fields"]["records"]:
                mt = r["mtype"]
                dt = dem_of(mt)
                entry_rec = {"name": r["name"], "mangled": mt, "type": dt,
                             "var": bool(r["flags"] & 1)}
                if t["kind"] == "enum":
                    item["cases"].append(entry_rec)
                else:
                    item["fields"].append(entry_rec)
        js[qn] = item

    with open(f"{out_prefix}.json", "w") as f:
        json.dump(js, f, indent=1, sort_keys=True)

    # human-readable
    with open(f"{out_prefix}.txt", "w") as f:
        for qn in sorted(js):
            item = js[qn]
            f.write(f"{item['kind']} {qn}\n")
            for c in item.get("cases", []):
                f.write(f"    case {c['name']}: {c.get('type') or ''}\n")
            for fl in item.get("fields", []):
                f.write(f"    {'var ' if fl['var'] else 'let '}{fl['name']}: {fl.get('type') or '?'}\n")
            f.write("\n")
    print(f"{len(js)} types -> {out_prefix}.json/.txt")


if __name__ == "__main__":
    main()
