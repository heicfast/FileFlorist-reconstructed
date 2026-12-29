#!/usr/bin/env python3
"""Print addresses of symbols whose DEMANGLED name starts with any of the given prefixes."""
import struct, sys
import os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
D=open(R+'/analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist','rb').read()
ncmds=struct.unpack_from('<I',D,16)[0]; off=32
for _ in range(ncmds):
    cmd,size=struct.unpack_from('<II',D,off)
    if cmd==2: symoff,nsyms,stroff,strsize=struct.unpack_from('<IIII',D,off+8); break
    off+=size
syms=open(R+'/analysis/ffmain_symbols.txt').read().split('\n'); dem=open(R+'/analysis/ffmain_demangled.txt').read().split('\n')
want={syms[i]:dem[i] for i in range(min(len(syms),len(dem))) if any(dem[i].startswith(p) for p in sys.argv[1:])}
out=[]
for i in range(nsyms):
    strx,typ,sect,desc,val=struct.unpack_from('<IBBHQ',D,symoff+16*i)
    end=D.index(b'\0',stroff+strx); n=D[stroff+strx:end].decode()
    if n in want: out.append((val,want[n]))
for v,n in sorted(out): print(f"{v:#x} {n[:120]}")
