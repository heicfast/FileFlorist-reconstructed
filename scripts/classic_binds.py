#!/usr/bin/env python3
"""Decode classic (non-chained) LC_DYLD_INFO(_ONLY) bind opcodes -> {vmaddr: symbol}.
lief's iterator segfaults on some binaries; this is a from-scratch decoder
against the documented dyld opcode format. Usage: classic_binds.py <macho> [out.json]
"""
import struct, sys, json

LC_SEGMENT_64 = 0x19
LC_DYLD_INFO_ONLY = 0x80000022
LC_DYLD_INFO = 0x22
LC_LOAD_DYLIB = 0xc

def main():
    path = sys.argv[1]
    data = open(path, "rb").read()
    assert data[:4] in (b"\xcf\xfa\xed\xfe", b"\xca\xfe\xba\xbe") or data[:4] == b"\xcf\xfa\xed\xfe"
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    segments = []   # (name, vmaddr, vmsize, fileoff, filesize)
    libs = ["self"]
    bind_off = bind_size = lazy_off = lazy_size = 0
    while off < len(data):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == LC_SEGMENT_64:
            name = data[off+8:off+24].split(b"\0")[0].decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off+24)
            segments.append((name, vmaddr, vmsize, fileoff, filesize))
        elif cmd in (LC_DYLD_INFO_ONLY, LC_DYLD_INFO):
            (bind_off, bind_size, weak_off, _, lazy_off, lazy_size) = struct.unpack_from("<IIIIII", data, off+8)
        elif cmd == LC_LOAD_DYLIB:
            so = struct.unpack_from("<I", data, off+8)[0]
            nm = data[off+so:off+cmdsize].split(b"\0")[0].decode()
            libs.append(nm)
        off += cmdsize
        if cmd == 0: break
        if off + 8 > len(data): break
    # count commands
        ncmds -= 1
        if ncmds <= 0: break

    def vm2off(vm):
        for (nm, va, vsz, fo, fsz) in segments:
            if va <= vm < va + vsz:
                o = fo + (vm - va)
                if o < len(data): return o
        return None

    def decode(blob, start_vm, ordinal=1, sym=""):
        """Decode a bind sub-opcode stream. Returns dict vmaddr->symbol."""
        out = {}
        i = 0
        vm = start_vm
        while i < len(blob):
            op = blob[i]; i += 1
            imm = op & 0xF0
            sub = op & 0x0F
            if op == 0x00:  # BIND_OPCODE_DONE
                break
            elif op == 0x10:  # SET_DYLIB_ORDINAL_IMM
                ordinal = imm
            elif op == 0x20:  # SET_DYLIB_ORDINAL_ULEB
                ordinal, i = uleb(blob, i)
            elif op == 0x30:  # SET_DYLIB_SPECIAL_IMM
                ordinal = -imm if imm else 0
            elif op == 0x40:  # SET_SYMBOL_TRAILING_FLAGS_IMM
                e = blob.index(b"\0", i)
                sym = blob[i:e].decode()
                i = e + 1
            elif op == 0x50:  # SET_TYPE_IMM
                pass
            elif op == 0x60:  # SET_ADDEND_SLEB
                _, i = sleb(blob, i)
            elif op == 0x70:  # SET_SEGMENT_AND_OFFSET_ULEB
                seg = imm
                add, i = uleb(blob, i)
                if seg < len(segments):
                    vm = segments[seg][1] + add
            elif op == 0x80:  # ADD_ADDR_ULEB
                add, i = uleb(blob, i)
                vm += add
            elif op == 0x90:  # DO_BIND
                o = vm2off(vm)
                if o is not None:
                    out[vm] = f"{sym}@{libs[ordinal] if 0 <= ordinal < len(libs) else ordinal}"
                vm += 8
            elif op == 0xA0:  # DO_BIND_ADD_ADDR_ULEB
                o = vm2off(vm)
                if o is not None:
                    out[vm] = f"{sym}@{libs[ordinal] if 0 <= ordinal < len(libs) else ordinal}"
                add, i = uleb(blob, i)
                vm += 8 + add
            elif op == 0xB0:  # DO_BIND_ADD_ADDR_IMM_SCALED
                o = vm2off(vm)
                if o is not None:
                    out[vm] = f"{sym}@{libs[ordinal] if 0 <= ordinal < len(libs) else ordinal}"
                vm += 8 + imm * 8
            elif op == 0xC0:  # DO_BIND_ULEB_TIMES_SKIPPING_ULEB
                count, i = uleb(blob, i)
                skip, i = uleb(blob, i)
                for _ in range(count):
                    o = vm2off(vm)
                    if o is not None:
                        out[vm] = f"{sym}@{libs[ordinal] if 0 <= ordinal < len(libs) else ordinal}"
                    vm += 8 + skip
            else:
                print(f"unknown opcode {op:#x} at {i-1}", file=sys.stderr)
                break
        return out

    result = {}
    if bind_off and bind_size:
        result.update(decode(data[bind_off:bind_off+bind_size], 0))
    if lazy_off and lazy_size:
        # lazy binds have their own stream, each bind starts fresh with seg+offset
        result.update(decode(data[lazy_off:lazy_off+lazy_size], 0))
    print(f"decoded {len(result)} classic binds")
    for k, v in list(result.items())[:5]:
        print(f"  {k:#x} -> {v}")
    if len(sys.argv) > 2:
        json.dump({str(k): v for k, v in result.items()}, open(sys.argv[2], "w"))

def uleb(blob, i):
    r = 0; s = 0
    while True:
        b = blob[i]; i += 1
        r |= (b & 0x7F) << s
        if not b & 0x80: return r, i
        s += 7

def sleb(blob, i):
    r = 0; s = 0
    while True:
        b = blob[i]; i += 1
        r |= (b & 0x7F) << s
        s += 7
        if not b & 0x80:
            if b & 0x40: r -= 1 << s
            return r, i

if __name__ == "__main__":
    main()
