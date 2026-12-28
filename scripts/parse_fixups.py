#!/usr/bin/env python3
"""Self-contained Mach-O chained fixups parser (no lief).

Decodes LC_DYLD_CHAINED_FIXUPS:
  header: 7 x u32 {version, starts_offset, imports_offset, symbols_offset,
                   imports_count, imports_format, symbols_format}
  imports (fmt 1): u32 {lib_ordinal:8, weak:1, name_offset:23} -> blob cstring
  pointer entries (fmt 6, empirically offset-based targets):
    rebase: {target:43 (offset from base), high8:8, next:11, bind:1, auth:1}
    bind:   {ordinal:16, zero:16, addend:19, next:11, bind:1, auth:1}

Outputs JSON: {"got": {"va": symbol_name}, "rebase": {"va": target_va}}
"""
import sys, struct, json

LC_DYLD_CHAINED_FIXUPS = 0x80000034
LC_SEGMENT_64 = 0x19


def main():
    path = sys.argv[1]
    out = sys.argv[2]
    data = open(path, "rb").read()
    assert data[:4] == b"\xcf\xfa\xed\xfe", "not LE arm64 Mach-O 64"
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    fixups = None
    segments = []
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == LC_DYLD_CHAINED_FIXUPS:
            dataoff, datasize = struct.unpack_from("<II", data, off + 8)
            fixups = (dataoff, datasize)
        elif cmd == LC_SEGMENT_64:
            segname = data[off + 8: off + 24].rstrip(b"\0").decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off + 24)
            segments.append((segname, vmaddr, vmsize, fileoff, filesize))
        off += cmdsize

    def va2off(va):
        for (name, vmaddr, vmsize, fileoff, filesize) in segments:
            if vmaddr <= va < vmaddr + vmsize:
                d = va - vmaddr
                if d < filesize:
                    return fileoff + d
        return None

    result = {"got": {}, "rebase": {}}
    if not fixups:
        print("no chained fixups")
        json.dump(result, open(out, "w"))
        return
    fo, fsz = fixups
    fx = data[fo: fo + fsz]
    (version, starts_offset, imports_offset, symbols_offset, imports_count,
     imports_format, symbols_format) = struct.unpack_from("<7I", fx, 0)
    print(f"fixups v{version}: starts@{starts_offset:#x} imports@{imports_offset:#x} "
          f"x{imports_count} fmt={imports_format} symbols@{symbols_offset:#x} fmt={symbols_format}")

    # imports -> names
    names = []
    for i in range(imports_count):
        v = struct.unpack_from("<I", fx, imports_offset + 4 * i)[0]
        name_off = v >> 9  # lib_ordinal:8 + weak:1, then name_offset:23
        a = symbols_offset + name_off
        end = fx.find(b"\x00", a)
        names.append(fx[a:end].decode("utf-8", "replace") if end > a else "")
    print(f"imports: {len(names)}, e.g. {names[:2]}")

    # base = lowest positive segment vmaddr
    base = min(vm for (_, vm, _, _, _) in segments if vm > 0)

    # starts
    seg_count = struct.unpack_from("<I", fx, starts_offset)[0]
    seg_info_offsets = struct.unpack_from(f"<{seg_count}I", fx, starts_offset + 4)
    stats = {"bind": 0, "rebase": 0}
    for si, sio in enumerate(seg_info_offsets):
        if sio == 0:
            continue
        b = starts_offset + sio
        (size, page_size, pointer_format, segment_offset, max_valid_pointer,
         page_count) = struct.unpack_from("<IHHQIH", fx, b)
        seg_va = base + segment_offset
        page_starts = struct.unpack_from(f"<{page_count}H", fx, b + 20)
        for pi, ps in enumerate(page_starts):
            if ps == 0xFFFF:
                continue
            page_va = seg_va + pi * page_size
            cur = ps
            guard = 0
            while cur is not None and cur < page_size and guard < 4096:
                guard += 1
                slot_va = page_va + cur
                f2 = va2off(slot_va)
                if f2 is None or f2 + 8 > len(data):
                    break
                v = struct.unpack_from("<Q", data, f2)[0]
                nxt = (v >> 51) & 0x7FF
                is_bind = (v >> 63) & 1
                is_auth = (v >> 62) & 1
                if is_bind:
                    ordinal = v & 0xFFFF
                    if ordinal < len(names):
                        result["got"][slot_va] = names[ordinal]
                    stats["bind"] += 1
                else:
                    target_off = v & 0x7FFFFFFFFFF
                    result["rebase"][slot_va] = base + target_off
                    stats["rebase"] += 1
                if nxt == 0:
                    break
                cur += nxt * 4
    print(f"decoded: {stats['bind']} binds, {stats['rebase']} rebases")
    json.dump({"got": {str(k): v for k, v in result["got"].items()},
               "rebase": {str(k): v for k, v in result["rebase"].items()}},
              open(out, "w"))
    sample = list(result["got"].items())[:5]
    for k, v in sample:
        print(f"  {k:#x} -> {v}")


if __name__ == "__main__":
    main()
