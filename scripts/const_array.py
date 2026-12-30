#!/usr/bin/env python3
"""const_array.py — decode Swift constant arrays / string structs in the original binary.

Usage: FF_REPO=<repo> python3 -I scripts/const_array.py 0xADDR [COUNT] [--stride 16] [--raw]
       FF_REPO=<repo> python3 -I scripts/const_array.py --dump 0xADDR 0xLEN     # every 16-byte slot

Layout (verified on the WorldWords.o / Classifier.o outlined read-only objects):
  outlined array literal  = 4 header words then 16-byte String slots:
      w0 = 0x8010000000000002 (storage object header, constant)
      w1 = metadata/flags word (chained-encoded, varies)   -- not needed
      w2 = count,  w3 = capacityAndFlags (capacity = w3 >> 1 == count)
  String slot (16 bytes: _countAndFlagsBits w0, _object w1):
    small string : top byte of w1 = 0xE0+count (ASCII) / 0xA0+count (non-ASCII),
                   bytes inline (8 from w0 + 7 from w1, little endian); dyld never
                   touches it -- no fixups in __TEXT.
    large string : w0 high nibble 0xC/0xD (flags) + count in the low 48 bits;
                   w1 = unslid pointer: target = w1 & 0x7FF_FFFF_FFFF (43 bits, from
                   image base 0x100000000) and the immortal flag 0x80 in bits 43-50
                   (the chained-fixup `high8` field position, i.e. bit 63 at run time).
                   w1's bits 51-61 are a `next` stride left over from the fixup layout.
`scripts/roobj.py` (older) assumed bit 63 of w1 is the flag and so missed the
large strings; it also predates the 4-word header reading.
"""
import os, sys, struct

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402

b = ff_fn.Bin()
BASE = next(vm for (_n, vm, _vs, _fo, _fs) in b.segs if _n == "__TEXT")


def u64(a):
    o = b.vm2off(a)
    return struct.unpack_from("<Q", b.data, o)[0] if o is not None else None


def w_at(a, n):
    o = b.vm2off(a)
    return struct.unpack_from("<%dQ" % n, b.data, o)


def decode_string(a):
    """Return (kind, text) for the String slot at vm address a."""
    w0, w1 = w_at(a, 2)
    disc = w1 >> 56
    if 0xA0 <= disc <= 0xEF and (disc & 0x0F) <= 15:
        n = (disc & 0x0F)
        rawb = w0.to_bytes(8, "little") + (w1 & ((1 << 56) - 1)).to_bytes(7, "little")
        try:
            s = rawb[:n].decode("utf8")
            if s.isprintable() or "\t" in s:
                return ("small", s)
        except UnicodeDecodeError:
            pass
    cnt = w0 & 0xFFFFFFFFFFFF
    if (w0 >> 60) in (0x1, 0xC, 0xD) and cnt < 100000 and (w1 >> 36):
        # The pointer word is a chained rebase: target = low 36 bits (unslid), the
        # 0x80 byte at bits 36-43 is Swift's immortal flag (-> bit 63), bits 52+ a
        # `next` stride. Flags 0xD0 (ASCII) / 0x10 (non-ASCII) both carry bit 60 =
        # isNativelyStored, so the pointer is utf8 - nativeBias(32): bytes at +0x20
        # (verified on a local swiftc -O compile: the reloc addend is
        # 0x8000000000000000 - 0x20). The count word is authoritative:
        # count = UTF-8 bytes, 0xD0 = ASCII, 0x10 = non-ASCII.
        tgt = w1 & 0xFFFFFFFFF
        if 0x1000 <= tgt < 0x8000000:
            o = b.vm2off(BASE + tgt + 0x20)
            if o is not None:
                raw = b.data[o:o + cnt]
                try:
                    if b.data[o + cnt] == 0:
                        return ("large", raw.decode("utf8"))
                    return ("large?", raw.decode("utf8", "replace"))
                except UnicodeDecodeError:
                    return ("large?", raw.decode("utf8", "replace"))
    return (None, (w0, w1))


def decode_array(a, maxn=100000):
    w0, w1, count, capf = w_at(a, 4)
    if w0 != 0x8010000000000002 or count == 0 or (capf >> 1) != count:
        return None
    out = []
    for i in range(min(count, maxn)):
        kind, val = decode_string(a + 32 + 16 * i)
        if kind is None:
            return ("NONSTRING", i, val, count)
        out.append(val)
    return out


def main():
    argv = sys.argv[1:]
    if argv[0] == "--dump":
        a = int(argv[1], 16); n = int(argv[2], 0)
        for i in range(0, n, 16):
            kind, val = decode_string(a + i)
            if kind:
                print(f"  +{i:04x}: {kind:5s} {val!r}")
            else:
                print(f"  +{i:04x}: raw   {val[0]:#018x} {val[1]:#018x}")
        return
    a = int(argv[0], 16)
    if "--raw" in argv:
        for i in range(0, 64, 8):
            print(f"  +{i:02x}: {u64(a + i):#018x}")
        return
    stride = int(argv[argv.index("--stride") + 1], 0) if "--stride" in argv else 16
    if stride != 16:
        n = int(argv[1], 0) if len(argv) > 1 and not argv[1].startswith("--") else 0
        for i in range(n):
            kind, val = decode_string(a + 32 + stride * i)
            print(f"  [{i}] {kind} {val!r}")
        return
    arr = decode_array(a)
    if isinstance(arr, tuple):
        print("NOT AN ARRAY OF STRINGS:", arr)
        w0, w1, count, capf = w_at(a, 4)
        print(f"header {w0:#x} {w1:#x} count {count} capflags {capf:#x}")
        return
    for i, s in enumerate(arr):
        print(f"{i:4d}  {s!r}")


if __name__ == "__main__":
    main()
