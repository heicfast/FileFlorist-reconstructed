#!/usr/bin/env python3
"""Segment __swift5_reflstr into per-compilation-unit groups and align with
the alphabetical .swift file order of each target.

The string pool is emitted per .o in link order (alphabetical file order within
a SwiftPM target), so field-name runs map 1:1 to source files.
"""
import sys, json
sys.path.insert(0, "/home/z/my-project/scripts")
from parse_swift5 import Parser

BIN = "/tmp/ffzip/files/volume-04/File Florist/File Florist.app/Contents/MacOS/File Florist"
MODULES = ["Tidy", "TidyCore", "FloristWidgetFace"]


def main():
    p = Parser(BIN)
    p.run()
    va, sz, data = p.m.sections["__swift5_reflstr"]
    strings = [s.decode("utf8", "replace") for s in bytes(data).split(b"\x00")]

    # fieldmd descriptors reference the string pool; descriptor order in
    # __swift5_fieldmd follows the same link order. Build (fd -> type, fields).
    fds = []
    seen_fd = set()
    for a, t in list(p.types.items()):
        if t["kind"] not in ("struct", "class", "enum"):
            continue
        if p.module_of(t) not in MODULES:
            continue
        fd = t.get("fieldDescriptor")
        if fd and fd not in seen_fd:
            seen_fd.add(fd)
            f = p.parse_field_descriptor(fd)
            if f and f["num"] > 0:
                names = [r["name"] for r in f["records"] if r["name"]]
                if names:
                    fds.append((fd, p.qualified_name(t), t["kind"], names))
    fds.sort()

    # map each field-name string address to the descriptors using it
    # find, for each fd, the index of its first field name in the string list
    # (string addresses are ascending within the pool)
    str_addrs = []
    a = va
    for s in bytes(data).split(b"\x00"):
        str_addrs.append(a)
        a += len(s) + 1

    import struct
    fd_first_name_addr = []
    for fd, qn, kind, names in fds:
        d = p.m.read(fd, 16)
        num = struct.unpack_from("<I", d, 12)[0]
        recsize = struct.unpack_from("<H", d, 10)[0]
        first = None
        for i in range(num):
            r = p.m.read(fd + 16 + i * recsize, 12)
            nrel = struct.unpack_from("<i", r, 8)[0]
            if nrel:
                first = fd + 16 + i * recsize + 8 + nrel
                break
        fd_first_name_addr.append(first if first else 0)

    # For each fd, find first name addr index
    import bisect
    groups = []  # (start_idx, [types])
    fd_infos = []
    for (fd, qn, kind, names), na in zip(fds, fd_first_name_addr):
        if na == 0:
            continue
        idx = bisect.bisect_left(str_addrs, na)
        if idx >= len(str_addrs):
            continue
        fd_infos.append((idx, qn, kind, names))

    # Types sorted by their first field-name string index = link order
    fd_infos.sort()
    out = []
    for idx, qn, kind, names in fd_infos:
        out.append({"nameIndex": idx, "type": qn, "kind": kind, "fields": names})
    json.dump(out, open("/home/z/my-project/analysis/FF_TYPE_ORDER.json", "w"), indent=0)
    print(f"{len(out)} typed field descriptors ordered by pool position")
    # Print condensed order for eyeballing
    for o in out:
        print(f"[{o['nameIndex']:5d}] {o['kind']:6s} {o['type']}: {', '.join(o['fields'][:8])}")


if __name__ == "__main__":
    main()
