#!/usr/bin/env python3
"""Decode stored-property mutability from __swift5_fieldmd in the original binary.

Each FieldRecord starts with a flags word: bit 0 = isIndirectCase, bit 1 = isVar
(Swift ABI, FieldRecordFlags). FF_FIELDS.json never records the var bit, so
this reads the records directly.

Usage: python3 -I fieldflags.py [TYPE ...]      # e.g. fieldflags.py KeyDetails Proposal
       python3 -I fieldflags.py --var          # every field that is a `var`
"""
import sys, os, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ffdis2

data, segs, sects, syms = ffdis2.load(ffdis2.BIN_DEFAULT)


def vm2off(a):
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if vmaddr <= a < vmaddr + vmsize:
            return fileoff + (a - vmaddr)
    return None


def i32(o):
    return struct.unpack_from("<i", data, o)[0]


def rel(o):
    """Relative pointer at file offset o -> vmaddr."""
    return o + 4 + i32(o) if False else None


def descriptors():
    for seg, sect, addr, size, offset in sects:
        if sect != "__swift5_fieldmd" or seg != "__TEXT":
            continue
        o, end = offset, offset + size
        while o + 16 <= end:
            # FieldDescriptor: mangledTypeName rel@0, superclass rel@4, kind u16@8,
            # recordSize u16@10, numFields u32@12, records@16
            mangled_type = addr + (o - offset) + i32(o)          # rel to field start
            num = struct.unpack_from("<I", data, o + 12)[0]
            rec_size = struct.unpack_from("<H", data, o + 10)[0] or 12
            tname = type_name_from_mangled(mangled_type)
            recs = []
            for k in range(num):
                r = o + 16 + k * rec_size
                flags = struct.unpack_from("<I", data, r)[0]
                fname = cstr_vm(addr + (r - offset) + 8 + i32(r + 8))
                mtype = addr + (r - offset) + 4 + i32(r + 4)
                recs.append((fname, flags, mtype))
            yield tname, recs, struct.unpack_from("<H", data, o + 8)[0]
            o += 16 + num * rec_size
            o = (o + 3) & ~3
        break


def cstr_vm(a):
    o = vm2off(a)
    if o is None:
        return None
    e = data.find(b"\0", o, o + 512)
    return data[o:e].decode("utf8", "replace") if e >= 0 else None


import re
KIND = {0: "module", 1: "extension", 2: "anonymous", 3: "protocol", 16: "class", 17: "struct", 18: "enum", 20: "opaque", 21: "closure"}


def read_q(a):
    o = vm2off(a)
    return struct.unpack_from("<Q", data, o)[0] if o is not None else None


def unchain(p):
    """DYLD_CHAINED_PTR_64 rebase: bit 63 set, low 32 bits = vm offset from the mach header."""
    if p is not None and p >> 63:
        return (p & 0xFFFFFFFF) | (((p >> 36) & 0xFF) << 56) | 0x100000000
    return p


def desc_name(a, depth=0):
    """ContextDescriptor at vmaddr a -> qualified name (module.parent.name)."""
    o = vm2off(a)
    if o is None or depth > 8:
        return "?"
    flags = struct.unpack_from("<I", data, o)[0]
    kind = flags & 0x1F
    parent = a + 4 + i32(o + 4)
    name = cstr_vm(a + 8 + i32(o + 8)) if kind != 1 else None
    parent_name = desc_name(parent, depth + 1) if i32(o + 4) else ""
    label = name or ("<%s>" % KIND.get(kind, kind) if kind != 0 else "")
    if kind == 1:
        return parent_name
    if parent_name and parent_name != "?" and not parent_name.startswith("<"):
        return parent_name + "." + label if label else parent_name
    return label


def type_name_from_mangled(a):
    """FieldDescriptor.mangledTypeName: 0x01 indirect / 0x02 direct symbolic ref to a context descriptor."""
    if a is None:
        return "?"
    o = vm2off(a)
    if o is None:
        return "?"
    tag = data[o]
    if tag in (1, 2):
        # VALIDATED (parse_swift5.py): rel32 is relative to its own field, i.e. a+1
        target = a + 1 + i32(o + 1)
        if tag == 2:
            # direct: target is a GOT slot / pointer to the descriptor
            q = read_q(target)
            target = unchain(q) if q else target
        return desc_name(target)
    return cstr_vm(a) or "?"


def demangle(m):
    """Type names in fieldmd are unqualified mangled names (8TidyCore10KeyDetailsV) or symbolic refs."""
    if not m:
        return m
    d = ffdis2.demangled("_$s" + m) if m[0].isdigit() or m[0] == "S" else m
    if d != "_$s" + m:
        return d
    # fallback: pull the identifiers out of the mangled name
    return ".".join(re.findall(r"(?<![0-9])[0-9]+([A-Za-z_][A-Za-z0-9_]*)", m)) or m


def main():
    want_var = "--var" in sys.argv
    wanted = [a for a in sys.argv[1:] if not a.startswith("--")]
    for tname, recs, _ in descriptors():
        if not tname:
            continue
        short = tname.split(" -> ")[0]
        if want_var:
            hits = [(f, fl) for f, fl, _ in recs if fl & 2]
            if hits:
                print("%-44s %s" % (short[:44], ", ".join(f for f, _ in hits)))
        elif any(w in short for w in wanted):
            print("== %s  [%d fields]" % (short, len(recs)))
            for f, fl, mt in recs:
                t = field_type_name(mt) if mt else "?"
                print("   %-4s %-24s flags=0x%x  %s" % ("var" if fl & 2 else "let", f, fl, t[:70]))


def field_type_name(a):
    """FieldRecord.mangledTypeName: plain string, or a symbolic reference to a context descriptor."""
    o = vm2off(a)
    if o is None:
        return "?"
    tag = data[o]
    if tag in (1, 2):
        return desc_name(a + 1 + i32(o + 1)) if tag == 1 else desc_name(unchain(read_q(a + 1 + i32(o + 1)) or 0))
    raw = cstr_vm(a) or ""
    d = ffdis2.demangled("_$s" + raw) if raw and raw[0].isdigit() else raw
    return d if d != "_$s" + raw else raw


if __name__ == "__main__":
    main()
