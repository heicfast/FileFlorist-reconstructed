#!/usr/bin/env python3
"""Find load addresses of symbols in a Mach-O by mangled-name substring.
Usage: python3 scripts/sym_addr.py <macho> <substr> [<substr>...]
Prints '0xADDR  mangled' sorted by address.
"""
import sys, struct, re

def main():
    path = sys.argv[1]
    substrs = sys.argv[2:]
    data = open(path, 'rb').read()
    ncmds = struct.unpack_from('<I', data, 16)[0]
    off = 32
    symoff = nsyms = stroff = strsize = 0
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from('<II', data, off)
        if cmd == 0x2:
            symoff, nsyms, stroff, strsize = struct.unpack_from('<IIII', data, off + 8)
        off += cmdsize
    out = []
    for i in range(nsyms):
        so = symoff + i * 16
        if so + 16 > len(data):
            break
        n_strx, n_type, n_sect, n_desc, n_value = struct.unpack_from('<IBBHQ', data, so)
        if n_value == 0:
            continue
        if n_strx >= strsize or stroff + n_strx >= len(data):
            continue
        s = data[stroff + n_strx:data.index(b'\0', stroff + n_strx)].decode('utf8', 'replace')
        for t in substrs:
            if t in s and not s.endswith('Tm'):
                out.append((n_value, s))
                break
    for a, s in sorted(set(out)):
        print(hex(a), s[:160])

if __name__ == '__main__':
    main()
