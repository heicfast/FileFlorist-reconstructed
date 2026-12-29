#!/usr/bin/env python3
"""Integer-valued double constants (mov/movk chains + movz lsl#48 + fmov) in an address range.
Usage: rangeconsts.py START END [min max]"""
import struct, sys
import os
import numpy as np, capstone
R=os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
D=open(R+'/analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist','rb').read()
BASE=0x100000000
s=int(sys.argv[1],16); e=int(sys.argv[2],16); lo=float(sys.argv[3]) if len(sys.argv)>3 else 2; hi=float(sys.argv[4]) if len(sys.argv)>4 else 4000
md=capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN); md.detail=True
regs={}
for x in md.disasm(D[s-BASE:e-BASE],s):
    m,o=x.mnemonic,x.operands
    if m in ('mov','movk','fmov') and o and o[0].type==capstone.arm64.ARM64_OP_REG:
        dn=md.reg_name(o[0].reg)
        if m=='mov' and o[1].type==capstone.arm64.ARM64_OP_IMM:
            regs[dn]=o[1].imm
            if (o[1].imm>>52) in (0x403,0x404,0x405,0x406,0x407,0x408,0x409,0x40A,0x40B):
                v=struct.unpack('<d',struct.pack('<Q',o[1].imm&(2**64-1)))[0]
                if lo<=v<=hi and v==int(v): print(f"{x.address:#x} {v:g} (movz)")
        elif m=='movk':
            sh=o[1].shift.value if o[1].shift.type else 0
            regs[dn]=regs.get(dn,0)&~(0xFFFF<<sh)|(o[1].imm<<sh)
            if sh==48:
                v=struct.unpack('<d',struct.pack('<Q',regs[dn]&(2**64-1)))[0]
                if lo<=v<=hi and v==int(v): print(f"{x.address:#x} {v:g}")
        elif m=='fmov' and o[1].type in (capstone.arm64.ARM64_OP_IMM,capstone.arm64.ARM64_OP_FP):
            v=o[1].fp
            if lo<=v<=hi and v==int(v): print(f"{x.address:#x} {v:g} (fmov)")
