#!/usr/bin/env python3
"""Map the appex's __stubs entries to their GOT-bound symbol names, then scan
__TEXT for direct-bl call sites. arm64 stub: ldr x16, [pc, #off]; br x16."""
import struct, sys

path = "analysis/original-bundle/File Florist.app/Contents/PlugIns/FloristWidgets.appex/Contents/MacOS/FloristWidgets"
data = open(path, "rb").read()
ncmds = struct.unpack_from("<I", data, 16)[0]
off = 32
segs = []
for _ in range(ncmds):
    cmd, cmdsize = struct.unpack_from("<II", data, off)
    if cmd == 0x19:
        name = data[off+8:off+24].split(b"\0")[0].decode()
        vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off+24)
        segs.append((name, vmaddr, vmsize, fileoff, filesize))
    off += cmdsize

def vm2off(vm):
    for (nm, va, vsz, fo, fsz) in segs:
        if va <= vm < va + vsz:
            return fo + (vm - va), nm
    return None, None

def read(vm, n):
    o, _ = vm2off(vm)
    return data[o:o+n] if o is not None else None

# sections: find __stubs and the fixups imports (bind names + GOT slots)
# Use the chained-fixups parse: imports -> symbol names; rebase/bind -> GOT slots
# Simpler: parse the __stubs section; each stub: ldr x16, [pc+#imm] -> GOT slot addr;
# then find which bind maps that slot. We need the bind table: reuse classic_binds
# output? The appex uses chained fixups — but with only 1 bind?! That was wrong —
# the fixups header read was garbage. Let's re-locate: LC at 0xa58: dataoff=0x205e0.
# The blob there started with 00 01 5f 00 ... — hmm that looked like strings.
# Actually the dataoff is a FILE offset; 0x205e0 bytes: '00 01 5f 00 cb 11 00 00'
# — could be: fixups_version=0x005f0100?? No. Let's hexdump the LC again precisely.
lc_off = 0xa58
d = struct.unpack_from("<II", data, lc_off+8)
print("chained fixups dataoff=%#x size=%#x" % d)
fo = d[0]
blob = data[fo:fo+d[1]]
print("first 40 bytes:", blob[:40].hex(" "))
