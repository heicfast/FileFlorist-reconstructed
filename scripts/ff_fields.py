#!/usr/bin/env python3
r"""ff_fields.py — print __swift5_field descriptors for the types matching a regex.

Usage: python3 -I ff_fields.py 'Tidy\.PetalShower' [...]
       (FF_REPO=<repo> to override the default repo root)
Ground truth for stored properties: name, mangled type, let/var (FieldRecord
flag bit 1 IsVar), indirect (bit 2, = `var` with an owning/optional box),
artificial (bit 3). Anonymous contexts (_ED31…) show as the private name
when the mangled context can be resolved through the reflection strings.
"""
import os, re, sys, struct

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("FF_REPO") or os.path.dirname(HERE)
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402


def read_cstr(b, vm):
    off = b.vm2off(vm)
    if off is None:
        return None
    end = b.data.index(b"\0", off)
    return b.data[off:end].decode("utf-8", "replace")


def mangled_at(b, ref_vm):
    """Mangled name string pointed at by the relative pointer AT ref_vm (the
    __swift5_fieldmd convention): latin-1 text, symbolic refs kept, with the
    string's own address recorded on b for resolve_mangled (which is relative to it)."""
    if ref_vm is None:
        return None
    o = b.vm2off(ref_vm)
    if o is None:
        return None
    rel = struct.unpack_from("<i", b.data, o)[0]
    t = ref_vm + rel
    so = b.vm2off(t)
    if so is None:
        return None
    raw = b.data
    i = 0
    while so + i < len(raw):
        c = raw[so + i]
        if c in (1, 2, 0x1b, 0x1c):
            i += 5
        elif c == 0:
            break
        else:
            i += 1
    s = raw[so:so + i]
    if not s:
        return None
    b._mangled_name_addr = t
    return s.decode("latin-1")


def field_type_addr(b, ref_vm):
    """The string address behind the relative pointer at ref_vm (for resolve())."""
    o = b.vm2off(ref_vm)
    if o is None:
        return None
    return ref_vm + struct.unpack_from("<i", b.data, o)[0]


def resolve(b, m, vm):
    """Resolve symbolic refs (relative to the string at vm) and demangle.
    Field types are relative mangled names without the `_$s` prefix."""
    if not m:
        return ""
    b._mangled_name_addr = vm
    r = ff_fn.resolve_mangled(b, m)
    if "\x01" in r or "\x02" in r or "\x1b" in r or "\x1c" in r:
        return r
    if "\x01" in r or "\x02" in r or "\x1b" in r or "\x1c" in r:
        return r
    # nested substitutions carry their own `_$s` prefix: one prefix for the whole name
    r = r.replace("_$s", "")
    return ff_fn.swift_demangle("_$s" + r) or r


def main():
    pats = [re.compile(p) for p in sys.argv[1:]] or [re.compile(".")]
    b = ff_fn.Bin(ff_fn.BIN_DEFAULT)
    b.cache = ff_fn.load_cache()
    d = b.data
    sec = [s for s in b.sects if s[0] == "__TEXT" and s[1] == "__swift5_fieldmd"]
    if not sec:
        sys.exit("no __swift5_fieldmd")
    _, _, addr, size, offset, *_ = sec[0]
    p = offset
    end = offset + size
    shown = 0
    while p + 16 <= end:
        vm = addr + (p - offset)
        mtype, sup, kind, recsize, n = struct.unpack_from("<iiHHI", d, p)
        q = p + 16
        tref = vm if mtype else None             # address of the relative pointer field
        tvm = field_type_addr(b, tref) if mtype else None
        tname = mangled_at(b, tref) or "?"
        tname_s = tname
        b._mangled_name_addr = tvm
        resolved = ff_fn.resolve_mangled(b, tname)   # symbolic refs -> mangled text (no demangle)
        if not any(pt.search(tname_s) or pt.search(resolved) for pt in pats):
            p = q + n * recsize
            continue
        dem = resolved if not resolved.startswith("_$s") else (ff_fn.swift_demangle(resolved) or resolved)
        shown += 1
        print(f"== {dem}   (0x{vm:x}, kind {kind}, {n} fields, mangled {tname_s})")
        for i in range(n):
            flags, ftype, fname = struct.unpack_from("<Iii", d, q + i * recsize)
            rvm = vm + 16 + i * recsize
            fref = rvm + 4 if ftype else None
            fvm = field_type_addr(b, fref) if ftype else None
            nvm = rvm + 8 + fname if fname else None
            ftype_s = mangled_at(b, fref) or ""
            fname_s = read_cstr(b, nvm) if nvm else "(anon)"
            fdem = resolve(b, ftype_s, fvm)
            isvar = bool(flags & 2)
            indirect = bool(flags & 4)
            artificial = bool(flags & 8)
            tag = ("var" if isvar else "let") + (" indirect" if indirect else "") + (" artificial" if artificial else "")
            print(f"   {fname_s:22s} {tag:18s} {fdem}   [{ftype_s}]")
        p = q + n * recsize
    if not shown:
        print("(no field descriptor matched)")


if __name__ == "__main__":
    main()
