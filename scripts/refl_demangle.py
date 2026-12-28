#!/usr/bin/env python3
"""Demangle Swift reflection-format mangled names (as passed to
___swift_instantiateConcreteTypeFromMangledNameV2): direct mangled text
plus indirect relative references (0x79 ... 0x47 terminator pairs).

Usage: refl_demangle.py <macho> <context_vmaddr> [<mangled_vmaddr> ...]
With just a context address, dumps the (offset,len) entry it points to.
"""
import struct
import sys

LC_SEGMENT_64 = 0x19


def load_segs(path):
    data = open(path, "rb").read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    segs = []
    symoff = nsyms = stroff = strsize = 0
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == LC_SEGMENT_64:
            name = data[off + 8:off + 24].split(b"\0")[0].decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off + 24)
            segs.append((name, vmaddr, vmsize, fileoff, filesize))
        elif cmd == 0x2:
            symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, off + 8)
        off += cmdsize
    return data, segs, (symoff, nsyms, stroff, strsize)


def vm2off(segs, addr):
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if vmaddr <= addr < vmaddr + vmsize:
            return fileoff + (addr - vmaddr)
    return None


class ReflDemangler:
    """Decode the reflection mangled-name grammar used by
    swift_getTypeByMangledNameInContextInMetadataState: the string may
    contain 4-byte or 2-byte relative indirect references introduced by
    0x79 and terminated by 0x47 (see Swift/ReflectionMirror.cpp).
    We only decode the structure and print symbol names for refs; the
    remaining direct text is the plain Swift mangling."""

    def __init__(self, data, segs, symtab):
        self.data = data
        self.segs = segs
        self.symtab = symtab

    def sym_at(self, vmaddr):
        # find a defined symbol exactly at vmaddr
        symoff, nsyms, stroff, strsize = self.symtab
        data = self.data
        best = None
        for i in range(nsyms):
            e = symoff + i * 16
            n_value = struct.unpack_from("<Q", data, e + 8)[0]
            if n_value == vmaddr:
                n_strx = struct.unpack_from("<I", data, e)[0]
                n_type = data[e + 4]
                if not (n_type & 0x0e):
                    continue
                s = data[stroff + n_strx:stroff + strsize].split(b"\0")[0]
                if not best:
                    best = s.decode(errors="replace")
        return best

    def decode(self, vmaddr, length):
        data = self.data
        o = vm2off(self.segs, vmaddr)
        raw = data[o:o + length]
        out = []
        i = 0
        while i < len(raw):
            b = raw[i]
            if b == 0x79 and i + 2 <= len(raw):  # indirect ref: 0x79 rel16 ... 0x47
                # find terminator 0x47 after at least 2 bytes
                j = i + 1
                # 2-byte relative
                rel = struct.unpack_from("<h", raw, i + 1)[0]
                # terminator scan: skip 0x79-relative pairs until 0x47
                k = i + 3
                while k < len(raw) and raw[k] != 0x47:
                    k += 1
                target = vmaddr + i + 1 + rel
                name = self.sym_at(target)
                out.append("<" + (name or hex(target)) + ">")
                i = k + 1
            elif b == 0x01 or b == 0x02:
                out.append(raw[i + 1:i + 1 + 8].decode("latin1"))
                i += 1
            else:
                out.append(chr(b))
                i += 1
        return "".join(out)


def main():
    path = sys.argv[1]
    data, segs, symtab = load_segs(path)
    d = ReflDemangler(data, segs, symtab)
    for arg in sys.argv[2:]:
        vm = int(arg, 0)
        o = vm2off(segs, vm)
        # entry: (rel32 offset, rel32 length)
        off_rel, len_rel = struct.unpack_from("<ii", data, o)
        str_vm = vm + off_rel
        so = vm2off(segs, str_vm)
        raw = data[so:so + len_rel]
        print(f"{vm:#x}: entry -> {str_vm:#x} len {len_rel}")
        print(f"  raw: {raw.hex()}")
        print(f"  decoded: {d.decode(str_vm, len_rel)[:400]}")


if __name__ == "__main__":
    main()
