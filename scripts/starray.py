#!/usr/bin/env python3
"""Decode a statically-initialised Swift Array of String / (String, Int) /
[String] in the original binary (the read-only objects and static lets).

Usage: python3 -I starray.py 0xADDR [--stride N] [--raw]
   Prints the array header (count, capacity) and each element.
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


def string_at(o):
    w0, w1 = struct.unpack_from("<QQ", data, o)
    if w1 >> 63 == 1 and (w0 >> 56) in (0xD0, 0xC0, 0xB0, 0xE0, 0x90):
        ptr = w1 & 0x7FFFFFFFFFFFFFFF
        cnt = w0 & 0xFFFFFFFFFFFF
        co = vm2off(ptr + 0x20)
        if co is not None and cnt < 4096:
            return data[co:co + cnt].decode("utf8", "replace")
    disc = w1 >> 56
    if 0xA0 <= disc <= 0xEF:
        n = (disc - 0xE0) if disc >= 0xE0 else (disc - 0xA0)
        if n <= 15:
            raw = w0.to_bytes(8, "little") + (w1 & ((1 << 56) - 1)).to_bytes(7, "little")
            try:
                return raw[:n].decode("utf8")
            except UnicodeDecodeError:
                pass
    return None


def main():
    addr = int(sys.argv[1], 16)
    stride = 16
    if "--stride" in sys.argv:
        stride = int(sys.argv[sys.argv.index("--stride") + 1], 0)
    o = vm2off(addr)
    count, cap = struct.unpack_from("<qq", data, o + 16)
    print("== 0x%x array count %d capacity 0x%x" % (addr, count, cap))
    for k in range(count):
        eo = o + 32 + k * stride
        parts = []
        for off in range(0, stride, 16):
            s = string_at(eo + off)
            if s is not None:
                parts.append(repr(s))
            else:
                w0, w1 = struct.unpack_from("<QQ", data, eo + off)
                if off + 16 <= stride:
                    iv = struct.unpack_from("<q", data, eo + off + 8)[0]
                    parts.append("<%016x %016x i64=%d>" % (w0, w1, iv))
        print("  [%2d] %s" % (k, " ".join(parts)))


if __name__ == "__main__":
    main()
