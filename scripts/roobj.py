#!/usr/bin/env python3
"""Decode Swift constant data in the original binary: outlined read-only
objects, static string/number arrays, small-string pairs.

Usage: python3 -I roobj.py 0xADDR LEN [--raw]
   Tries, per 16-byte slot, the native Swift String layout
   (word0 = count | flags, word1 = object pointer | 0x8000...) and prints
   the literal; slots that do not look like a string are dumped as two u64
   (so numbers / discriminator bytes / pointers stay visible).
"""
import sys, os, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ffdis2

data, segs, sects, syms = ffdis2.load(ffdis2.BIN_DEFAULT)


def vm2off(a):
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if vmaddr <= a < vmaddr + vmsize:
            return fileoff + (a - vmaddr)
    return None


def main():
    addr = int(sys.argv[1], 16)
    length = int(sys.argv[2], 0)
    raw = "--raw" in sys.argv
    stride = 16
    if "--stride" in sys.argv:
        stride = int(sys.argv[sys.argv.index("--stride") + 1], 0)
    skip = 32 if "--skiphdr" in sys.argv else 0
    o = vm2off(addr)
    blob = data[o:o + length]
    print("== 0x%x + %d (%s)" % (addr, length, ",".join("%s,%s" % (s[0], s[1]) for s in sects if s[2] <= addr < s[2] + s[3])))
    if raw:
        for i in range(0, len(blob), 16):
            print("  +%03x: %s" % (i, blob[i:i + 16].hex(" ")))
        return
    if stride != 16:
        # static array of (String, payload) tuples: 32-byte array header, then elements
        cnt, cap = struct.unpack_from("<qq", blob, 16)
        print("  [array header: count %d, capacity/flags 0x%x]" % (cnt, cap))
        for k in range(cnt):
            o = skip + k * stride
            if o + stride > len(blob):
                break
            w0, w1 = struct.unpack_from("<QQ", blob, o)
            rawb = w0.to_bytes(8, "little") + (w1 & ((1 << 56) - 1)).to_bytes(7, "little")
            disc = w1 >> 56
            label = None
            if 0xA0 <= disc <= 0xAF or 0xE0 <= disc <= 0xEF:
                n = (disc & 0x0F)
                if 0xE0 <= disc <= 0xEF:
                    n = disc - 0xE0
                else:
                    n = disc - 0xA0
                try:
                    label = rawb[:n].decode("utf8")
                except UnicodeDecodeError:
                    label = None
            rest = blob[o + 16:o + stride]
            vals = struct.unpack_from("<%dq" % (len(rest) // 8), rest, 0) if len(rest) >= 8 else ()
            print("  [%2d] %r  %s  (%s)" % (k, label, vals, rest.hex(" ") if not vals else ""))
        return
    i = 0
    while i < len(blob):
        w0, w1 = struct.unpack_from("<QQ", blob, i)
        kind = ""
        # small string: top byte of w1 in 0xA0..0xEF and w0 bytes printable
        disc = w1 >> 56
        rawb = w0.to_bytes(8, "little") + (w1 & ((1 << 56) - 1)).to_bytes(7, "little")
        n = None
        if 0xA0 <= disc <= 0xAF:
            n = disc - 0xA0
        elif 0xE0 <= disc <= 0xEF:
            n = disc - 0xE0
        if n is not None and n <= 15:
            try:
                s = rawb[:n].decode("utf8")
                if s.isprintable():
                    kind = "small"
                    print("  +%03x: small  %r" % (i, s))
                    i += 16
                    continue
            except UnicodeDecodeError:
                pass
        # large literal: flags byte 0xD0 (ASCII) or 0x10 (non-ASCII) on w0; w1 is a
        # chained rebase: target = low 36 bits (unslid), 0x80 at bits 36-43 is the
        # immortal flag, bits 51+ a `next` stride (bit 63 is NOT the flag -- the
        # old test made every large string fall through to the raw dump).
        if (w0 >> 60) in (0x1, 0xC, 0xD) and (w1 >> 36):
            ptr = 0x100000000 + (w1 & 0xFFFFFFFFF)
            cnt = w0 & 0xFFFFFFFFFFFF
            co = vm2off(ptr + 0x20)
            if co is not None and cnt < 4096:
                s = data[co:co + cnt].decode("utf8", "replace")
                if all(32 <= ord(c) < 127 or c in "\n\t" for c in s):
                    print("  +%03x: string %r" % (i, s))
                    i += 16
                    continue
        # heap/immortal object pointer pair (array/set header): count, capacity
        a, b = struct.unpack_from("<qq", blob, i)
        f0, f1 = struct.unpack_from("<dd", blob, i)
        print("  +%03x: %016x %016x   (i64 %d %d | f64 %r %r | %s)" % (i, w0, w1, a, b, f0, f1, rawb[:8]))
        i += 16


if __name__ == "__main__":
    main()
