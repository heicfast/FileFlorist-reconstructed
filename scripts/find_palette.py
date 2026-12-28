#!/usr/bin/env python3
"""Scan the appex __TEXT for WidgetPalette.color's code pattern:
   ubfx (extract 0xFF lanes from UInt32) + scvtf/fdiv (to Double /255)
   + scheme compare. Then print the function and all bl-sites into it."""
import struct, sys
import capstone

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

text = [s for s in segs if s[0] == "__TEXT"][0]
# executable range: whole __TEXT
fo, va, sz = text[3], text[1], text[2]
code = data[fo:fo+sz]
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)

# 1) find candidate "WidgetPalette.color": windows with ubfx + scvtf nearby
ins_list = list(md.disasm(code, va))
print("instructions:", len(ins_list))
idx_ubfx = [i for i, ins in enumerate(ins_list) if ins.mnemonic == "ubfx"]
idx_scvtf = [i for i, ins in enumerate(ins_list) if ins.mnemonic == "scvtf"]
print("ubfx sites:", len(idx_ubfx), "scvtf sites:", len(idx_scvtf))

# candidate: scvtf within 60 instrs after an ubfx, >= 3 scvtf in window (r,g,b)
cands = []
for i in idx_ubfx:
    win = [j for j in idx_scvtf if 0 < j - i < 80]
    if len(win) >= 3:
        cands.append(i)
print("color-fn candidates at instr idx:", cands[:10])
for i in cands[:3]:
    lo, hi = max(0, i-12), min(len(ins_list), i+90)
    print("=" * 60)
    for ins in ins_list[lo:hi]:
        print(f"{ins.address:#x}  {ins.mnemonic:<8} {ins.op_str}")
