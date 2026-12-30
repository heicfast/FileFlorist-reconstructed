#!/usr/bin/env python3
"""litdump.py — decode an outlined Swift array literal of Strings in the original
binary. Usage: FF_REPO=<repo> python3 -I scripts/litdump.py 0xADDR COUNT [--raw]

Each element is a 16-byte Swift String: small strings are two words (word0 =
bytes, word1 = bytes | 0xE0|count in the top byte); large strings are
(count|flags, bridge object) where the bridge object is
[target:43 offset from the image base | Swift's native/immortal bias] as a
DYLD_CHAINED_PTR_64 rebase entry, and the object holds [count][flags][bytes]."""
import os, sys, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn

b = ff_fn.Bin()
BASE = 0x100000000


def vm2off(a):
    for name, vmaddr, vmsize, fileoff, filesize in b.segs:
        if vmaddr <= a < vmaddr + vmsize:
            return a - vmaddr + fileoff
    raise SystemExit("addr not mapped: %#x" % a)


def u64(a):
    return struct.unpack_from("<Q", b.data, vm2off(a))[0]


def decode_string(a):
    w0, w1 = u64(a), u64(a + 8)
    disc = w1 >> 56
    if 0xE0 <= disc <= 0xEF:                       # small string
        count = disc & 0x0F
        raw = struct.pack("<QQ", w0, w1)[:count]
        return raw.decode("utf-8", "replace"), "small"
    count = w0 & 0xFFFFFFFFFFFF
    flags = w0 >> 56
    is_ascii = bool(w0 >> 63 & 1)
    t = w1 & ((1 << 43) - 1)
    if t == 0:
        return None, "not a string"
    # the bridge pointer targets a 32-byte immortal-object header: [16-byte heap
    # header][count][flags] then the bytes — verified on six slots whose counts
    # match the bytes at ptr+32 and on no other candidate
    obj = BASE + t + 32
    raw = b.data[vm2off(obj):vm2off(obj) + count]
    try:
        s = raw.decode("ascii" if is_ascii else "utf-8")
    except UnicodeDecodeError:
        s = raw.decode("utf-8", "replace")
    return s, "large(bytes=%#x, count=%d, flags=%#02x)" % (obj, count, flags)


def main():
    addr = int(sys.argv[1], 0)
    count = int(sys.argv[2], 0)
    raw = "--raw" in sys.argv
    for i in range(count):
        a = addr + 16 * i
        if raw:
            print("%#x: %016x %016x" % (a, u64(a), u64(a + 8)))
            continue
        s, kind = decode_string(a)
        if s is None:
            print("%#x: %016x %016x  (not a string)" % (a, u64(a), u64(a + 8)))
        else:
            print("%#x: [%s] %r" % (a, kind, s))


main()
