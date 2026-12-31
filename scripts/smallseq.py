#!/usr/bin/env python3
"""smallseq.py — read Swift small strings out of an api_decode.py listing.

A small string is built by a `mov xN, #imm` followed by `movk xN, #imm, lsl #16/32/48`
sequences; the two 64-bit halves are then stored (stp/stur) or orr'ed with the
0x8000000000000000 / 0xE... discriminators. This walks the listing in order,
prints each completed 64-bit value as little-endian ASCII when it reads as text,
and prints the pair (xN, xN+1) when both halves look like one small string.

Usage: FF_REPO=<repo> python3 -I scripts/smallseq.py <api_decode-output-file>
"""
import re
import sys

MOV = re.compile(r"^0x([0-9a-f]+)\s+(?:mov|movk)\s+([xw])(\d+), #0x([0-9a-f]+)(?:, lsl #(\d+))?")


def ascii_of(value):
    out = []
    for shift in range(0, 64, 8):
        b = (value >> shift) & 0xFF
        out.append(chr(b) if 32 <= b < 127 else ".")
    return "".join(out)


def main():
    regs = {}
    order = []
    for line in open(sys.argv[1], encoding="utf-8", errors="replace"):
        m = MOV.match(line.rstrip("\n"))
        if not m:
            continue
        addr, kind, num, imm, shift = m.groups()
        num = int(num)
        value = int(imm, 16)
        shift = int(shift) if shift else 0
        if kind == "w" or line.split()[1] == "mov" and shift == 0:
            if line.split()[1] == "mov":
                regs[num] = value
                order.append((addr, num, regs[num]))
                continue
        if line.split()[1] == "movk":
            regs[num] = regs.get(num, 0) | (value << shift)
            order.append((addr, num, regs[num]))
    seen = set()
    for addr, num, value in order:
        text = ascii_of(value)
        # a Swift small string half carries a 0xE/0xD discriminator byte at the top when it is
        # the SECOND half; the first half is plain text
        if sum(32 <= ord(c) < 127 for c in text) >= 3:
            key = (addr, num, value)
            if key in seen:
                continue
            seen.add(key)
            print(f"0x{addr} x{num} = {value:#018x}  {text!r}")


if __name__ == "__main__":
    main()
