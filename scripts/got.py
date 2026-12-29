#!/usr/bin/env python3
"""Resolve GOT stubs / call targets to bound symbol names.

Usage:
  got.py <stub_addr> [...]        # decode adrp/ldr/br stub -> GOT slot -> symbol
  got.py --dis 0xADDR [len]       # run ffdis2 and annotate unresolved bl targets
  got.py --slot 0xGOTSLOT         # look up one GOT slot
Env: FF_REPO (repo root) defaults to the clone in this workspace.
"""
import sys, os, json, struct, subprocess, re
import os

REPO = os.environ.get("FF_REPO", os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
BIN = os.path.join(REPO, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist")

_cache = {}


def load():
    if "d" in _cache:
        return _cache
    data = open(BIN, "rb").read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    segs = []
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == 0x19:
            name = data[off + 8:off + 24].split(b"\0")[0].decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off + 24)
            segs.append((name, vmaddr, vmsize, fileoff, filesize))
        off += cmdsize
    fix = json.load(open(os.path.join(REPO, "analysis/FF_FIXUPS.json")))
    got = {int(k): v for k, v in fix["got"].items()}
    # line-parallel demangle table for in-binary symbols
    dem = {}
    try:
        syms = open(os.path.join(REPO, "analysis/ffmain_symbols.txt"), errors="replace").read().splitlines()
        dems = open(os.path.join(REPO, "analysis/ffmain_demangled.txt"), errors="replace").read().splitlines()
        for s, d in zip(syms, dems):
            if s.startswith("_$s") and s not in dem:
                dem[s] = d
    except FileNotFoundError:
        pass
    _cache.update(d=data, segs=segs, got=got, dem=dem)
    return _cache


def vm2off(vm):
    c = load()
    for nm, va, vsz, fo, fsz in c["segs"]:
        if va <= vm < va + vsz:
            return fo + (vm - va)
    return None


def pretty(m):
    c = load()
    if m in c["dem"]:
        return c["dem"][m]
    # readability aid: pull identifier runs out of the mangled name
    ids = re.findall(r"[0-9]+([A-Za-z_][A-Za-z0-9_]*)", m)
    tail = m[:40] + ("…" if len(m) > 40 else "")
    return f"{tail}  ~{'.'.join(ids[:8])}"


def stub_target(addr):
    o = vm2off(addr)
    if o is None:
        return None
    c = load()
    ins = struct.unpack_from("<III", c["d"], o)
    # adrp x16, page ; ldr x16, [x16, #off] ; br x16
    w0, w1, w2 = ins
    if (w2 & 0xFFFFFC1F) != 0xD61F0000 or (w1 & 0xFFC00000) != 0xF9400000 or (w0 & 0x9F000000) != 0x90000000:
        return None
    rd = (w0 >> 0) & 0x1F
    rn = (w1 >> 5) & 0x1F
    if rd != 16 or rn != 16:
        return None
    immlo = (w0 >> 29) & 3
    immhi = (w0 >> 5) & 0x7FFFF
    imm = (immhi << 2) | immlo
    if imm & (1 << 20):
        imm -= 1 << 21
    page = (addr & ~0xFFF) + (imm << 12)
    off12 = ((w1 >> 10) & 0xFFF) << 3
    return page + off12


def resolve(addr):
    c = load()
    slot = stub_target(addr)
    if slot is not None and slot in c["got"]:
        return slot, c["got"][slot]
    return None, None


def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        return
    if args[0] == "--slot":
        c = load()
        for a in args[1:]:
            s = int(a, 16)
            print(f"slot {a}: {pretty(c['got'].get(s, '<not a bind>'))}")
        return
    if args[0] == "--dis":
        addr = args[1]
        n = args[2] if len(args) > 2 else "0x200"
        env = dict(os.environ, FF_REPO=REPO)
        out = subprocess.run([sys.executable, "-I", os.path.join(REPO, "scripts/ffdis2.py"), addr, n],
                             capture_output=True, text=True, env=env)
        out = out.stdout or out.stderr
        for line in out.splitlines():
            m = re.search(r"bl\s+#(0x[0-9a-f]+)\s*(-> .*)?$", line)
            if m and not m.group(2):
                t = int(m.group(1), 16)
                slot, sym = resolve(t)
                if sym:
                    line += f"   -> GOT[{hex(slot)}] {pretty(sym)}"
            print(line)
        return
    for a in args:
        slot, sym = resolve(int(a, 16))
        if sym:
            print(f"{a}: GOT[{hex(slot)}] = {pretty(sym)}")
        else:
            print(f"{a}: not a stub bind")


if __name__ == "__main__":
    main()
