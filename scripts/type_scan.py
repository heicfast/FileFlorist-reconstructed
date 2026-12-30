#!/usr/bin/env python3
"""type_scan.py — list every nominal type descriptor in __swift5_types whose (demangled) name
matches a regex, with its descriptor address and stored fields.

Usage: FF_REPO=<repo> python3 -I type_scan.py REGEX [--fields]
Without --fields only the names and addresses are printed (fast overview of a file's types).
"""
import os
import re
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn  # noqa: E402

b = ff_fn.Bin()


def off(a):
    for seg, sect, addr, size, o, flags, r1, r2 in b.sects:
        if addr and addr <= a < addr + size:
            return o + (a - addr)
    return None


def u32(a):
    return struct.unpack_from("<i", b.data, off(a))[0]


def cstr(a):
    o = off(a)
    e = b.data.find(b"\0", o)
    return b.data[o:e].decode("latin-1")


DEMANGLE = [d for d in ("/tmp/swift-full/usr/bin/swift-demangle", "/tmp/tc/usr/bin/swift-demangle",
                        "/usr/bin/swift-demangle") if os.path.exists(d)]
_cache = {}


def swift_demangle(m):
    if not m or not DEMANGLE:
        return m
    if m not in _cache:
        import subprocess
        try:
            out = subprocess.run([DEMANGLE[0], "-compact"], input=m.encode("latin-1"), capture_output=True, timeout=10)
            _cache[m] = out.stdout.decode("utf-8", "replace").strip()
        except Exception:  # noqa: BLE001
            _cache[m] = m
    return _cache[m]


def read_mangled(a):
    """A FieldRecord's mangled type name: NUL-terminated, but symbolic references
    (0x01 direct / 0x02 indirect + int32 relative pointer) may contain embedded NULs."""
    o = off(a)
    out = bytearray()
    i = 0
    while True:
        c = b.data[o + i]
        if c == 0:
            break
        out.append(c)
        i += 1
        if c in (1, 2):
            out += b.data[o + i:o + i + 4]
            i += 4
    return out.decode("latin-1")


def fields_of(desc):
    """(name, mangled type with symbolic references resolved) per stored field."""
    out = []
    try:
        fields = desc + 16 + u32(desc + 16)
        n = u32(fields + 12)
        rec = fields + 16
        for i in range(n):
            r = rec + 12 * i
            m, f = u32(r + 4), u32(r + 8)
            if m:
                out.append((cstr(r + 8 + f) if f else "?", resolve_mangled(r + 4 + m)))
            else:
                out.append((cstr(r + 8 + f) if f else "?", ""))
    except Exception as ex:  # noqa: BLE001
        out.append(("<error %s>" % ex, ""))
    return out


def resolve_mangled(a):
    """Replace each symbolic reference (0x01 direct descriptor / 0x02 indirect through a slot)
    with the plain type name it stands for; then demangle the whole mangling."""
    o = off(a)
    out = []
    i = 0
    while True:
        c = b.data[o + i]
        if c == 0:
            break
        if c in (1, 2):
            rel = struct.unpack_from("<i", b.data, o + i + 1)[0]
            t = a + i + 1 + rel
            mangled = None
            if c == 2:
                mangled = b.pointer(t)
                if not isinstance(mangled, str) or mangled.startswith("0x"):
                    mangled = b.slot_name(t)
            else:
                mangled = b.exact_sym(t)
                if not mangled and off(t) is not None:  # an unlabelled descriptor: read its name
                    k = u32(t) & 0x1F
                    base = 8 if k in (16, 17, 18) else 4
                    try:
                        mangled = cstr(t + base + u32(t + base))
                    except Exception:  # noqa: BLE001
                        mangled = None
            if mangled:
                # a nominal type descriptor ...VMn / ...OMn -> the type ...V / ...O
                if mangled.endswith("Mn") and len(mangled) > 3:
                    mangled = mangled[:-2]
                name = b.swift_demangle_name(mangled) if mangled.startswith("_$s") or mangled.startswith("$s") else mangled
                out.append(name if name and name != mangled else f"<0x{t:x}>")
            else:
                out.append(f"<0x{t:x}>")
            i += 5
        else:
            out.append(chr(c))
            i += 1
    m = "".join(out)
    if "<" in m:
        return m
    if any(ch.isalpha() and not m.startswith("$s") for ch in m) and any(ch in m for ch in "."):
        return m  # already contains a resolved type name; leave the rest mangled
    return swift_demangle("$s" + m) if m and not m.startswith("$s") else m


def main():
    rx = re.compile(sys.argv[1])
    want_fields = "--fields" in sys.argv
    for seg, sect, addr, size, o, flags, r1, r2 in b.sects:
        if sect != "__swift5_types":
            continue
        for i in range(size // 4):
            rel = struct.unpack_from("<i", b.data, o + 4 * i)[0]
            desc = addr + 4 * i + rel
            kind = u32(desc) & 0x1F
            try:
                name_off = 8 if kind in (16, 17, 18) else 4  # class/enum/protocol have a parent pointer first
                name = cstr(desc + name_off + u32(desc + name_off))
            except Exception:  # noqa: BLE001
                continue
            full = demangle(desc, name)
            if not rx.search(full):
                continue
            print(f"{desc:#x} {full}")
            if want_fields:
                for n, (fname, mangled) in enumerate(fields_of(desc)):
                    print(f"   {n:2d} {fname:28} {swift_demangle(mangled) if mangled else ''}")


def demangle(desc, name):
    """Walk the parent chain so nested types print as Outer.Inner."""
    parts = [name]
    kind = u32(desc) & 0x1F
    d = desc
    for _ in range(8):
        if kind in (16, 17, 18):
            parent = d + 4 + u32(d + 4)
            if u32(d) & 0x80 or off(parent) is None:  # indirect parent: a pointer to a pointer
                po = off(parent)
                if po is None:
                    break
                parent = struct.unpack_from("<Q", b.data, po)[0]
            if off(parent) is None:
                break
            pk = u32(parent) & 0x1F
            if pk not in (16, 17, 18, 0x12, 0x13):
                # extension descriptor etc. — stop
                break
            pn_off = 8 if pk in (16, 17, 18) else 4
            try:
                pn = cstr(parent + pn_off + u32(parent + pn_off))
            except Exception:  # noqa: BLE001
                break
            if pk in (0x12, 0x13):  # extension context: keep walking its parent
                d, kind = parent, pk
                continue
            parts.append(pn)
            d, kind = parent, pk
        else:
            break
    return ".".join(reversed(parts))


if __name__ == "__main__":
    main()
