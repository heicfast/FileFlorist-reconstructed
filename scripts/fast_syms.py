#!/usr/bin/env python3
"""Fast symbol lookup: search the Mach-O symtab for name substrings.
Usage: fast_syms.py <macho> <substring> [<substring>...]
Prints address + mangled name for each match (defined symbols only).
"""
import sys
import struct


def main():
    path = sys.argv[1]
    needles = sys.argv[2:]
    data = open(path, "rb").read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    symoff = nsyms = stroff = strsize = 0
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == 0x2:  # LC_SYMTAB
            symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, off + 8)
        off += cmdsize

    strtab = data[stroff:stroff + strsize]
    # Pre-find all matching string offsets once
    matches = set()
    for n in needles:
        nb = n.encode()
        idx = 0
        while True:
            idx = strtab.find(nb, idx)
            if idx < 0:
                break
            # align to start of the string (after previous NUL)
            start = strtab.rfind(b"\x00", 0, idx) + 1
            matches.add(start)
            idx += len(nb)

    out = []
    for i in range(nsyms):
        e = symoff + i * 16
        n_strx = struct.unpack_from("<I", data, e)[0]
        if n_strx not in matches:
            continue
        n_type = data[e + 4]
        if not (n_type & 0x0e):  # must be defined in a section
            continue
        n_value = struct.unpack_from("<Q", data, e + 8)[0]
        end = strtab.find(b"\x00", n_strx)
        name = strtab[n_strx:end].decode(errors="replace")
        out.append((n_value, name))

    for v, s in sorted(out):
        print(f"{v:#x} {s}")


if __name__ == "__main__":
    main()
