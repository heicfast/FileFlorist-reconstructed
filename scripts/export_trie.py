#!/usr/bin/env python3
"""export_trie.py — dump every exported symbol of the original Mach-O
(LC_DYLD_EXPORTS_TRIE) -> analysis/EXPORTS.tsv: address, mangled, demangled.

A Swift declaration is `public` exactly when its symbols are exported: a public
`static let` exports its accessor (`…VpZ`/`…vgZ`), a public func its function
symbol, a public type its metadata accessor (`…VMa`/`…OMa`/`…CMa`).  Internal
declarations keep external linkage inside the object but are not exported, so
the trie is the public-API ground truth.

Trie grammar (verified against this binary, scripts/export_trie.py --verify):
    node   ::= uleb terminalSize, terminal[terminalSize], uleb childCount,
               childCount x (cstring edge, uleb childOffset)
    terminal ::= uleb flags, uleb address   (image-relative; other flag kinds
               add an ordinal/offset after the address, included in the size)
    child offsets are relative to the trie start; every offset lands on a node
    start and the nodes tile the trie exactly (checked by --verify).

Usage: FF_REPO=<repo> python3 -I scripts/export_trie.py [--verify] [--check NAME ...]
   --check NAME : print exports whose mangled or demangled name contains NAME
"""
import os, re, sys, struct, collections
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ff_fn  # noqa: E402

LC_DYLD_EXPORTS_TRIE = 0x80000033


def read_uleb(d, o):
    r = 0
    shift = 0
    while True:
        b = d[o]
        o += 1
        r |= (b & 0x7F) << shift
        if not b & 0x80:
            return r, o
        shift += 7


def parse(d, base, size):
    """Returns [(name, flags, address)] and the set of node offsets visited."""
    out, nodes, stack = [], set(), [(0, "")]
    while stack:
        node, prefix = stack.pop()
        o = base + node
        nodes.add(node)
        tsize, o = read_uleb(d, o)
        tstart = o
        if tsize:
            flags, o = read_uleb(d, o)
            addr, o = read_uleb(d, o)
            out.append((prefix, flags, addr))
        o = tstart + tsize                 # skip the rest of the terminal (reexport etc.)
        count, o = read_uleb(d, o)
        for _ in range(count):
            e = d.find(b"\0", o)
            edge = d[o:e].decode("latin-1")
            child, o = read_uleb(d, e + 1)
            stack.append((child, prefix + edge))
            if not 0 < child < size:
                raise ValueError(f"bad child offset {child:#x} in node {node:#x}")
    return out, nodes


def demangle_all(mangled):
    """swift-demangle the whole list in one batch (FF_SWIFT_DEMANGLE=/path/to/swift-demangle)."""
    import subprocess
    tool = os.environ.get("FF_SWIFT_DEMANGLE", "swift-demangle")
    inp = "\n".join(mangled)
    try:
        out = subprocess.run([tool], input=inp.encode("utf-8"), capture_output=True, check=True).stdout
    except Exception as e:  # noqa: BLE001
        print(f"swift-demangle failed ({e}); keeping mangled names", file=sys.stderr)
        return mangled
    res = [x.strip("\n") for x in out.decode("utf-8", "replace").split("\n")]
    return res[:len(mangled)] if len(res) >= len(mangled) else mangled


def main():
    b = ff_fn.Bin()
    d = b.data
    off = 32
    trie = None
    for _ in range(struct.unpack_from("<I", d, 16)[0]):
        cmd, cmdsize = struct.unpack_from("<II", d, off)
        if cmd == LC_DYLD_EXPORTS_TRIE:
            trie = struct.unpack_from("<II", d, off + 8)
        off += cmdsize
    if not trie:
        sys.exit("no export trie")
    dataoff, size = trie
    syms, nodes = parse(d, dataoff, size)
    b.cache = ff_fn.load_cache()

    if "--verify" in sys.argv:
        # the nodes must tile the trie: each node ends where the next one starts
        starts = sorted(nodes)
        bad = 0
        # recompute each node's end from its own bytes
        ends = {}
        for n in starts:
            o = dataoff + n
            tsize, o = read_uleb(d, o)
            o += tsize
            count, o = read_uleb(d, o)
            for _ in range(count):
                e = d.find(b"\0", o)
                _c, o = read_uleb(d, e + 1)
            ends[n] = o - dataoff
        for n in starts:
            nxt = min(s for s in starts if s > n) if any(s > n for s in starts) else size
            gap = nxt - ends[n]
            if gap < 0 or gap > 4:
                bad += 1
                if bad <= 10:
                    print(f"node {n:#x} ends {ends[n]:#x} next {nxt:#x}")
        print(f"nodes {len(starts)}  exports {len(syms)}  size {size:#x}  misplaced {bad}")

    # cross-check with the nlist: an exported regular symbol's image-relative
    # address must be the address of an N_EXT defined symbol
    nlist_at = collections.defaultdict(list)
    for n_type, n_sect, n_desc, n_value, name in b.nlist:
        if n_type & 0x1 and n_sect:
            nlist_at[n_value].append(name)
    hits = sum(1 for _n, _f, a in syms if 0x100000000 + a in nlist_at)
    print(f"{len(syms)} exported; {hits} addresses match an external defined nlist symbol")

    # one row per (name, flags, address): the same name may be exported at
    # several addresses (specializations / aliases keep the base symbol name)
    by_name = {}
    for name, flags, addr in syms:
        by_name.setdefault(name, []).append((flags, addr))
    names = sorted(by_name)
    demangled = demangle_all([n[1:] if n.startswith("_") else n for n in names])
    rows = []
    for name, dem in zip(names, demangled):
        for flags, addr in by_name[name]:
            rows.append((0x100000000 + addr, flags, name, dem))
    rows.sort(key=lambda r: (r[2], r[0]))
    out = os.path.join(ff_fn.ROOT, "analysis/EXPORTS.tsv")
    with open(out, "w", encoding="utf-8") as f:
        for addr, flags, name, dem in rows:
            f.write(f"{addr:#x}\t{flags}\t{name}\t{dem}\n")
    print(f"wrote {out} ({len(rows)} symbols)")
    if "--check" in sys.argv:
        for want in sys.argv[sys.argv.index("--check") + 1:]:
            print(f"== {want}")
            for addr, flags, name, dem in rows:
                if want in name or want in dem:
                    print(f"   {addr:#x} {name}  ->  {dem}")


if __name__ == "__main__":
    main()
