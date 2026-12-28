#!/usr/bin/env python3
"""Dump all symbolic-ref targets (0x01 direct + 0x02 indirect) from field metadata."""
import sys, struct, json
sys.path.insert(0, "/home/z/my-project/scripts")
from parse_swift5 import Parser

BIN = sys.argv[1] if len(sys.argv) > 1 else '/tmp/ffzip/files/volume-04/File Florist/File Florist.app/Contents/MacOS/File Florist'
p = Parser(BIN)
p.run()

refs = []  # (mtype_str_addr, tag, rel, field_type_name, field_name)
for addr, t in list(p.types.items()):
    if t['kind'] not in ('struct', 'class', 'enum'):
        continue
    if p.module_of(t) not in ('Tidy', 'TidyCore', 'FloristWidgetFace'):
        continue
    fd = t.get('fieldDescriptor')
    if not fd:
        continue
    d = p.m.read(fd, 16)
    if not d:
        continue
    num = struct.unpack_from('<I', d, 12)[0]
    recsize = struct.unpack_from('<H', d, 10)[0]
    for i in range(num):
        raddr = fd + 16 + i * recsize
        r = p.m.read(raddr, 12)
        if not r:
            continue
        mrel = struct.unpack_from('<i', r, 4)[0]
        nrel = struct.unpack_from('<i', r, 8)[0]
        fname = p.m.cstr(raddr + 8 + nrel) if nrel else b''
        fname = fname.decode('utf8', 'replace') if fname else ''
        if not mrel:
            continue
        mt = raddr + 4 + mrel
        raw = p.m.read(mt, 6)
        if raw and raw[0] in (1, 2):
            rel = struct.unpack_from('<i', raw, 1)[0]
            refs.append({"str": mt, "tag": raw[0], "rel": rel,
                         "type": p.qualified_name(t), "field": fname})
print(f"{len(refs)} symbolic refs")
json.dump(refs, open('/tmp/symrefs.json', 'w'))
