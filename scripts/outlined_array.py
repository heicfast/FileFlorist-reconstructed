#!/usr/bin/env python3
"""outlined_array.py — decode an outlined read-only [String] (or [[String]]) array literal
of the original File Florist binary at a Mach-O address.

Usage: FF_REPO=<repo> python3 -I outlined_array.py 0xADDR [...]        # ADDR = array header
       (elements start at ADDR + 0x20; the count is at ADDR + 0x10).  The code loads
       the first element with `ldp xN, xM, [xBase, #-8]`, so the header is xBase + 0x18.
String layout (64-bit, Swift 6.2 _StringObject): (countAndFlags, object).
  object word top nibble 0xE : small ASCII, count = object >> 56 & 0xF, bytes = countAndFlags
  object word top nibble 0xA-0xD with bit 61 set : small non-ASCII (count in the nibble)
  object word top nibble 0x8 : large immortal literal: bytes at (object & 0x0FFF_FFFF_FFFF_FFFF)
                               biased by -0x2000_0000_0000_0000 (nativeBias); count in countAndFlags
"""
import os, sys, struct

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("FF_REPO") or os.path.dirname(HERE)
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402

b = ff_fn.Bin(ff_fn.BIN_DEFAULT)


def u64(vm):
    return struct.unpack_from("<Q", b.data, b.vm2off(vm))[0]


def swift_string(vm):
    cf, obj = u64(vm), u64(vm + 8)
    top = obj >> 60
    if top == 0xE or (0xA <= top <= 0xD and (obj >> 61) & 1):
        n = (obj >> 56) & 0xF
        raw = struct.pack("<QQ", cf, obj)[:n]
        return raw.decode("utf-8", "replace")
    # large immortal literal (count in cf's low 48 bits): the object word is a
    # DYLD_CHAINED_PTR_64_OFFSET-encoded pointer whose (empirically verified, 7/7 by
    # count match on this binary) target is image base + (obj & 0xFFFF_FFFF) + 0x20
    ptr = 0x100000000 + (obj & 0xFFFF_FFFF) + 0x20
    if b.vm2off(ptr) is not None:
        o = b.vm2off(ptr)
        end = b.data.index(b"\0", o, o + 0x2000)
        s = b.data[o:end].decode("utf-8", "replace")
        if len(s.encode("utf-8")) != (cf & 0xFFFFFFFFFFFF):
            s += f"  (count field {cf & 0xFFFFFFFFFFFF} != {len(s.encode('utf-8'))} bytes?)"
        return s
    return f"<string object word {obj:#x} countAndFlags {cf:#x}>"


def main():
    for a in sys.argv[1:]:
        vm = int(a, 0)
        hdr = u64(vm + 0x10)
        count = hdr & 0xFFFFFFFFFFFFFFFF
        if count > 256:
            print(f"== array @0x{vm:x}: header {hdr:#x} — not an array header (count {count})"); continue
        print(f"== array @0x{vm:x}: count {count}, elements at 0x{vm + 0x20:x}")
        for i in range(count):
            e = vm + 0x20 + 16 * i
            print(f"   [{i}] 0x{e:x}  {swift_string(e)!r}")


if __name__ == "__main__":
    main()
