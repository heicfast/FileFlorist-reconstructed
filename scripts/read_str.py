#!/usr/bin/env python3
"""Read a length-prefixed string at a VM address in the original binary.
Usage: read_str.py <vmaddr-hex> <count> [--raw]"""
import sys, struct

data = open('analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist', 'rb').read()
ncmds = struct.unpack_from('<I', data, 16)[0]
off = 32
segs = []
for _ in range(ncmds):
    cmd, cmdsize = struct.unpack_from('<II', data, off)
    if cmd == 0x19:
        name = data[off+8:off+24].split(b'\0')[0].decode()
        vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<QQQQ', data, off+24)
        segs.append((name, vmaddr, vmsize, fileoff, filesize))
    off += cmdsize

def read_at(vm, count):
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if vmaddr <= vm < vmaddr + vmsize:
            fo = fileoff + (vm - vmaddr)
            return data[fo:fo+count]
    return None

vm = int(sys.argv[1], 16)
count = int(sys.argv[2]) if len(sys.argv) > 2 else 32
raw = read_at(vm, count)
if '--raw' in sys.argv:
    print(repr(raw))
else:
    print(vm, count, repr(raw))
# also print the surrounding NUL-terminated string
b = read_at(vm, 128)
if b:
    z = b.split(b'\0')[0]
    print('zstring:', z.decode('utf-8', 'replace'))
