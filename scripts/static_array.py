#!/usr/bin/env python3
"""static_array.py — decode a statically emitted Swift [String] constant in the original binary.

Usage: FF_REPO=<repo> python3 -I static_array.py 0xARRAY_ADDR [count]
       (count defaults to the array header's third word)

An array literal of string literals is emitted as a __DATA_CONST/__const
_ContiguousArrayStorage: header (refcount, count-and-flags, count) followed by
16-byte String entries — small strings inline (discriminator byte 0xE0|n in
the second word), longer ones as shared literals (pointer to start-32 and a
length word).  Set/array literal initialisers (`Set(arrayLiteral:)`,
`_allocateBufferUninitialized`) iterate exactly this storage, so the entry
order is the source order.
"""
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402


def decode_array(b, vm, count=None):
    """Return [(value, kind)] for the array storage at `vm` (count defaults to the header)."""
    d = b.data

    def off(a):
        for seg, sect, addr, size, o, flags, r1, r2 in b.sects:
            if addr and addr <= a < addr + size:
                return o + (a - addr), f"{seg}/{sect}"
        return None, None

    def swift_str(a):
        """One 16-byte String entry.  Small strings: bytes 0-7 in word0, bytes 8-13 plus
        the 0xE0|count byte in word1.  Large/shared literals (the idiom of every dump:
        `mov x0, #count; movk x0, #flags` / `orr x1, ptr`): word0 = count|flags, word1 =
        pointer to the storage object (= string start - 32, chained-fixup bits on top)."""
        o, sec = off(a)
        w0, w1 = struct.unpack_from("<QQ", d, o)
        disc = w1 >> 56
        if (disc & 0xF0) in (0xE0, 0xA0):          # 0xE0 small ASCII, 0xA0 small with non-ASCII bytes
            n = disc & 0xF
            raw = struct.pack("<QQ", w0, w1 & 0x00FFFFFFFFFFFFFF)[:n]
            return raw.decode("utf-8", "replace"), "small"
        length = w0 & 0xFFFFFFFFFFFF
        # DYLD_CHAINED_PTR_64: low 36 bits are the target offset from the image base (0x100000000)
        for cand in (0x100000000 + (w1 & 0xFFFFFFFFF), w1 & 0x7FFFFFFFFF, w1):
            for start in (cand + 32, cand):          # shared literal: pointer = start - 32
                oo, _ = off(start)
                if oo is None:
                    continue
                e = d.find(b"\0", oo)
                if e >= 0 and e - oo == length:
                    return d[oo:e].decode("utf-8", "replace"), "large"
        return f"<unresolved w0={w0:#x} w1={w1:#x}>", "?"

    o, sec = off(vm)
    hdr = struct.unpack_from("<QQQ", d, o)
    if count is None:
        count = hdr[2]
    return [(swift_str(vm + 0x20 + 16 * i), sec, hdr) for i in range(count)]


def swift_literal(values):
    return "[" + ", ".join('"' + v.replace("\\", "\\\\").replace('"', '\\"') + '"' for v, _ in values) + "]"


def main():
    b = ff_fn.Bin()
    vm = int(sys.argv[1], 16)
    count = int(sys.argv[2]) if len(sys.argv) > 2 else None
    rows = decode_array(b, vm, count)
    (v0, k0), sec, hdr = rows[0]
    print(f"storage {vm:#x} ({sec}) header={[hex(x) for x in hdr]} count={len(rows)}")
    for i, ((s, kind), _, _) in enumerate(rows):
        print(f"{i:3d} {kind:5s} {s!r}")
    print("swift:", swift_literal([(s, k) for (s, k), _, _ in rows]))


if __name__ == "__main__":
    main()
