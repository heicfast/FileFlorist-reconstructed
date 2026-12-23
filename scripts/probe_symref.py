#!/usr/bin/env python3
"""Probe symbolic-reference encoding in __swift5_fieldmd with a known type."""
import sys, struct
sys.path.insert(0, "/home/z/my-project/scripts")
from parse_swift5 import Parser, Bin

BIN = "/tmp/ffzip/files/volume-04/File Florist/File Florist.app/Contents/MacOS/File Florist"
p = Parser(BIN)
p.run()  # populate all type descriptors first

# find Tidy's FolderCard-ish struct with field _model, or AppModel fields
cands = []
for addr, t in list(p.types.items()):
    if t["name"] == "FolderCard":
        cands.append((addr, t))
for addr, t in cands[:2]:
    fd = t.get("fieldDescriptor")
    print(f"FolderCard @{addr:#x} kind={t['kind']} fd={fd:#x} module={p.module_of(t)}")
    d = p.m.read(fd, 32)
    num = struct.unpack_from("<I", d, 12)[0]
    recsize = struct.unpack_from("<H", d, 10)[0]
    print(f"  fd numfields={num} recsize={recsize}")
    for i in range(min(num, 4)):
        raddr = fd + 16 + i * recsize
        r = p.m.read(raddr, 12)
        flags = struct.unpack_from("<I", r, 0)[0]
        mrel = struct.unpack_from("<i", r, 4)[0]
        nrel = struct.unpack_from("<i", r, 8)[0]
        fname = p.m.cstr(raddr + 8 + nrel)
        mt_addr = raddr + 4 + mrel
        raw = p.m.read(mt_addr, 16)
        print(f"  field {fname!r} flags={flags:#x} mtype@{mt_addr:#x} raw={raw!r}")
        if raw and raw[0] in (1, 2):
            # try interpretations of the rel32 at raw[1:5]
            rel = struct.unpack_from("<i", raw, 1)[0]
            tag_pos = mt_addr
            for label, cand in [
                ("base=tag", tag_pos + rel),
                ("base=offset_field", tag_pos + 1 + rel),
                ("base=after5", tag_pos + 5 + rel),
            ]:
                hdr = p.m.read(cand, 8)
                if hdr:
                    flags2 = struct.unpack_from("<I", hdr, 0)[0]
                    kind2 = flags2 & 0x1F
                    if kind2 in (16, 17, 18, 3):
                        # try name
                        nrel2 = struct.unpack_from("<i", hdr, 8)[0]
                        nm = p.m.cstr(cand + 8 + nrel2)
                        print(f"      interp {label}: {cand:#x} -> kind={kind2} name={nm!r}")
                    else:
                        print(f"      interp {label}: {cand:#x} kind={kind2} (not a type)")
                else:
                    print(f"      interp {label}: {cand:#x} unreadable")
