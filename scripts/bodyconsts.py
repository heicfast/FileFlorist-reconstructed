#!/usr/bin/env python3
"""List every double constant materialised inside one function (mov/movk chains,
movz lsl#48, and the __const pool loads ldr d/q) with addresses.
Usage: bodyconsts.py 0xADDR [maxlen]"""
import struct, sys, bisect, re
import os
import numpy as np, capstone
R=os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
D=open(R+'/analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist','rb').read()
BASE=0x100000000
start=int(sys.argv[1],16); maxlen=int(sys.argv[2],0) if len(sys.argv)>2 else None
ncmds=struct.unpack_from('<I',D,16)[0]; off=32
for _ in range(ncmds):
    cmd,size=struct.unpack_from('<II',D,off)
    if cmd==2: symoff,nsyms,stroff,strsize=struct.unpack_from('<IIII',D,off+8); break
    off+=size
addrs=sorted({struct.unpack_from('<IBBHQ',D,symoff+16*i)[4] for i in range(nsyms)})
i=bisect.bisect_right(addrs,start)
end=addrs[i] if i<len(addrs) else start+0x2000
if maxlen: end=min(end,start+maxlen)
md=capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN); md.detail=True
ins=list(md.disasm(D[start-BASE:end-BASE],start))
regs={}
for k,x in enumerate(ins):
    m,o=x.mnemonic,x.operands
    if m in ('mov','movk','fmov') and o and o[0].type==capstone.arm64.ARM64_OP_REG:
        dn=md.reg_name(o[0].reg)
        if m=='mov' and o[1].type==capstone.arm64.ARM64_OP_IMM:
            regs[dn]=o[1].imm
        elif m=='movk':
            sh=o[1].shift.value if o[1].shift.type else 0
            regs[dn]=regs.get(dn,0)&~(0xFFFF<<sh)|(o[1].imm<<sh)
            if sh==48 and dn in regs:
                v=struct.unpack('<d',struct.pack('<Q',regs[dn]&(2**64-1)))[0]
                print(f"{x.address:#x} {dn} = {v!r}  (0x{regs[dn]&(2**64-1):016x})")
        elif m=='mov' and o[1].type==capstone.arm64.ARM64_OP_IMM:
            pass
        elif m=='fmov' and o[1].type in (capstone.arm64.ARM64_OP_IMM,capstone.arm64.ARM64_OP_FP):
            print(f"{x.address:#x} {dn} = {o[1].fp!r}  (fmov)")
    elif m in ('ldr','ldp','ldur') and o and o[0].type==capstone.arm64.ARM64_OP_REG and md.reg_name(o[0].reg)[0] in 'dq' and o[1].type==capstone.arm64.ARM64_OP_MEM:
        b=md.reg_name(o[1].mem.base); disp=o[1].mem.disp
        a=regs.get(b)
        if a is not None and 0x100000000<=a+disp<0x101000000:
            n=2 if md.reg_name(o[0].reg)[0]=='q' else 1
            vs=struct.unpack_from('<'+'d'*n,D,a+disp-BASE)
            print(f"{x.address:#x} {md.reg_name(o[0].reg)} = [0x{a+disp:x}] {vs}")
