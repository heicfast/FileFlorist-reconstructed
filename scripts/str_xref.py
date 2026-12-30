#!/usr/bin/env python3
"""str_xref.py — which functions reference a string (or an address) in the original binary.

Usage:
  FF_REPO=<repo> python3 -I str_xref.py "some literal" ["another" ...]
  FF_REPO=<repo> python3 -I str_xref.py @0xADDR [@0xADDR ...]      # any data address
  FF_REPO=<repo> python3 -I str_xref.py --dump "literal"            # also print 3 insns around each hit

Every `adrp xN, page` + `add/sub xN, xN, #imm` pair in __text is resolved in one
vectorised pass (numpy); a pair hits when its address is the target or, for a
string, target + 0x20 (Swift's shared-literal encoding keeps start-32). Each hit
is mapped to its debug-map function.  Strings are searched in every Mach-O of
the original bundle (main, reader, both appexes) and hits in the main binary are
resolved.
"""
import os
import sys
import bisect

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402


def text_words(b):
    for segname, sectname, addr, size, offset, flags, r1, r2 in b.sects:
        if sectname == "__text" and segname == "__TEXT":
            return addr, np.frombuffer(b.data[offset:offset + size], dtype="<u4")
    raise SystemExit("no __text")


def adrp_add_pairs(words, base):
    """Return (insn_addr, target) arrays for every adrp followed by add/sub on the same register."""
    w = words.astype(np.uint32)
    is_adrp = (w & np.uint32(0x9F000000)) == np.uint32(0x90000000)
    idx = np.nonzero(is_adrp)[0]
    idx = idx[idx + 1 < len(w)]
    a = w[idx]
    immlo = (a >> 29) & 3
    immhi = (a >> 5) & 0x7FFFF
    imm = (immhi << 2) | immlo
    imm = np.where(imm & (1 << 20), imm - (1 << 21), imm).astype(np.int64)
    pc = base + idx.astype(np.int64) * 4
    page = (pc & ~0xFFF) + (imm << 12)
    rd = a & 0x1F
    n = w[idx + 1]
    is_add = ((n & np.uint32(0xFF800000)) == np.uint32(0x91000000)) & (((n >> 5) & 0x1F) == rd)
    is_sub = ((n & np.uint32(0xFF800000)) == np.uint32(0xD1000000)) & (((n >> 5) & 0x1F) == rd)
    imm12 = ((n >> 10) & 0xFFF).astype(np.int64)
    imm12 = np.where((n >> 22) & 1, imm12 << 12, imm12)
    target = np.where(is_add, page + imm12, np.where(is_sub, page - imm12, -1))
    ok = (is_add | is_sub) & (target >= 0)
    return pc[ok] + 4, target[ok]


class Funcs:
    def __init__(self, b):
        self.items = []
        for key, fns in ff_fn.debug_map(b).items():
            for f in fns:
                if f.get("size"):
                    self.items.append((f["addr"], f["addr"] + f["size"], key, f["name"]))
        self.items.sort()
        self.starts = [x[0] for x in self.items]

    def at(self, a):
        i = bisect.bisect_right(self.starts, a) - 1
        if i >= 0:
            s, e, key, name = self.items[i]
            if s <= a < e:
                return key, name, s
        return None, None, None


def main():
    b = ff_fn.Bin()
    b.cache = ff_fn.load_cache()  # mangled -> demangled (debug_map needs it)
    base, words = text_words(b)
    pcs, targets = adrp_add_pairs(words, base)
    order = np.argsort(targets)
    targets, pcs = targets[order], pcs[order]
    funcs = Funcs(b)
    args = sys.argv[1:]
    dump = "--dump" in args
    args = [a for a in args if a != "--dump"]
    app = os.path.join(ff_fn.ROOT, "analysis/original-bundle/File Florist.app/Contents")
    blobs = {
        "main": b.data,
        "reader": open(os.path.join(app, "MacOS/FloristReader"), "rb").read(),
        "widgets": open(os.path.join(app, "PlugIns/FloristWidgets.appex/Contents/MacOS/FloristWidgets"), "rb").read(),
        "badges": open(os.path.join(app, "PlugIns/FloristBadges.appex/Contents/MacOS/FloristBadges"), "rb").read(),
    }
    for arg in args:
        if arg.startswith("@"):
            addrs = [(int(arg[1:], 16), "main", "address")]
        else:
            s = arg.encode("utf-8")
            addrs = []
            for name, blob in blobs.items():
                start = 0
                while True:
                    i = blob.find(s, start)
                    if i < 0:
                        break
                    if i == 0 or blob[i - 1] == 0:  # start of a C string
                        vm = i
                        if name == "main":
                            for seg, sect, a, size, off, flags, r1, r2 in b.sects:
                                if a and off <= i < off + size:
                                    vm = a + (i - off)
                                    break
                        addrs.append((vm, name, arg))
                    start = i + 1
        print(f"== {arg!r}")
        if not addrs:
            print("   not found in any original binary")
            continue
        for vm, which, label in addrs:
            print(f"   {which} @ {vm:#x}")
            if which != "main":
                continue
            for t in ({vm, vm + 0x20} if not arg.startswith("@") else {vm}):
                lo = np.searchsorted(targets, t)
                hi = np.searchsorted(targets, t, side="right")
                for pc in pcs[lo:hi]:
                    key, name, start = funcs.at(int(pc))
                    print(f"      <- {int(pc):#x} in [{key[0]}/{key[1]}] {name[:150] if name else '?'}")
                    if dump:
                        ff_fn.dump(b, int(pc) - 8, 20, raw=True)
    return 0


if __name__ == "__main__":
    sys.exit(main() or 0)
