#!/usr/bin/env python3
"""Print the enclosing demangled function for each hex address argument."""
import struct, bisect, sys
import os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
D=open(R+'/analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist','rb').read()
ncmds=struct.unpack_from('<I',D,16)[0]; off=32
for _ in range(ncmds):
    cmd,size=struct.unpack_from('<II',D,off)
    if cmd==2: symoff,nsyms,stroff,strsize=struct.unpack_from('<IIII',D,off+8); break
    off+=size
syms=open(R+'/analysis/ffmain_symbols.txt').read().split('\n'); dem=open(R+'/analysis/ffmain_demangled.txt').read().split('\n')
dmap={syms[i]:dem[i] for i in range(min(len(syms),len(dem)))}
funcs=[]
for i in range(nsyms):
    strx,typ,sect,desc,val=struct.unpack_from('<IBBHQ',D,symoff+16*i)
    if 0x100002868<val<0x1005f8000:
        end=D.index(b'\0',stroff+strx); funcs.append((val,D[stroff+strx:end].decode()))
funcs=sorted(set(funcs)); fa=[f[0] for f in funcs]
for a in sys.argv[1:]:
    a=int(a,16); i=bisect.bisect_right(fa,a)-1
    n=dmap.get(funcs[i][1]) or funcs[i][1]
    print(f"{a:#x} {n[:150]}")
