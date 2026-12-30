#!/usr/bin/env python3
"""List the ObjC selector sends (objc stubs + selref loads) of a function, in order.
Usage: FF_REPO=<repo> python3 -I scripts/ffobjc.py 0xADDR [size]"""
import sys, re, struct, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fffn
def main():
    va=int(sys.argv[1],16); size=int(sys.argv[2],0) if len(sys.argv)>2 else None
    data,segs,sects,syms,dem,binds,stubmap,objcstub,md=fffn.load()
    if size is None:
        import bisect; sv=sorted(syms); i=bisect.bisect_right(sv,va); size=(sv[i] if i<len(sv) else va+4000)-va
    strs,calls,dis,types,fps=fffn.inventory(va,None,size,{})
    pend={}
    for line in dis:
        m=re.match(r'0x([0-9a-f]+)\s+(\w+)\s+([^;]*)',line)
        if not m: continue
        a,mn,op=int(m.group(1),16),m.group(2),m.group(3).strip()
        if mn=='adrp':
            try: r,imm=op.split(', '); pend[r]=int(imm.lstrip('#'),16)
            except ValueError: pass
        elif mn=='ldr' and '[' in op:
            mm=re.search(r'(\w+), \[(\w+)(?:, #0x([0-9a-f]+))?\]',op)
            if mm and mm.group(2) in pend:
                tgt=pend[mm.group(2)]+(int(mm.group(3),16) if mm.group(3) else 0)
                sg=fffn.sect_of(sects,tgt)
                if sg and 'selrefs' in sg:
                    off,_=fffn.vm2off(segs,tgt); raw=struct.unpack_from('<Q',data,off)[0]
                    t=raw & ((1<<36)-1)
                    if t: t+=0x100000000
                    s=fffn.cstr_at(data,segs,t) if t else None
                    print(f"  {a:#x} @selector({s})")
                elif tgt in binds:
                    print(f"  {a:#x} GOT {fffn.demangle(dem,binds[tgt][0])[:120]}")
        elif mn in ('bl','b') and op.startswith('#0x'):
            t=int(op.lstrip('#'),16)
            if t in objcstub: print(f"  {a:#x} objc_msgSend$({objcstub[t]})")
            elif t in stubmap and stubmap[t] and ('objc' in stubmap[t] or 'NSSave' in stubmap[t] or 'AppKit' in stubmap[t] or 'NSApplication' in stubmap[t] or 'NSOpen' in stubmap[t]): print(f"  {a:#x} {stubmap[t]}")
            elif t in syms and ('objc' in syms[t]): print(f"  {a:#x} {fffn.demangle(dem,syms[t])[:120]}")
main()
