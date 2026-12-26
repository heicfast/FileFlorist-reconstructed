#!/usr/bin/env python3
"""Resolve a code address to the nearest named symbol (for stub/target identification).
Usage: python3 scripts/near_sym.py <macho> <hexaddr> [<hexaddr>...]
"""
import sys, struct, bisect

def load(path):
    data = open(path, 'rb').read()
    ncmds = struct.unpack_from('<I', data, 16)[0]
    off = 32
    syms = {}
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from('<II', data, off)
        if cmd == 0x2:
            symoff, nsyms, stroff, strsize = struct.unpack_from('<IIII', data, off + 8)
            for i in range(nsyms):
                e = symoff + i * 16
                n_strx, n_type, n_sect, n_desc, n_value = struct.unpack_from('<IBBHQ', data, e)
                if n_value == 0 or n_strx >= strsize:
                    continue
                nm = data[stroff + n_strx:data.index(b'\0', stroff + n_strx)].decode('utf8', 'replace')
                if nm and not nm.startswith('l_'):
                    syms.setdefault(n_value, nm)
        off += cmdsize
    return syms

def main():
    path = sys.argv[1]
    syms = load(path)
    items = sorted(syms.items())
    addrs = [a for a, _ in items]
    for arg in sys.argv[2:]:
        t = int(arg, 16)
        i = bisect.bisect_right(addrs, t) - 1
        if i >= 0:
            a, nm = items[i]
            print(f'{arg} -> {hex(a)} +{t-a}: {nm[:120]}')

if __name__ == '__main__':
    main()
