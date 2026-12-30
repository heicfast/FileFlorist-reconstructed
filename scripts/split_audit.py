#!/usr/bin/env python3
"""split_audit.py — for every `split(separator: "\n"...)` in the sources, say what the
original binary's function actually calls: the keypath newline split
(whereSeparator: \\.isNewline), a separator split (`separator:`), or nothing found.
Usage: FF_REPO=<repo> python3 -I scripts/split_audit.py [file.swift ...]"""
import os, sys, re, struct, bisect, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn
b = ff_fn.Bin(); b.cache = ff_fn.load_cache()
sec = b.sections_by_name['__text']; va, size = sec[2], sec[3]
data = b.data[b.vm2off(va):b.vm2off(va)+size]
calls = collections.defaultdict(list)
for i in range(0, len(data)-4, 4):
    w = struct.unpack_from('<I', data, i)[0]
    if (w >> 26) == 0x25:
        imm = w & 0x3FFFFFF
        if imm & 0x2000000: imm -= 0x4000000
        calls[va + i + imm*4].append(va + i)
addrs = [a for a, _ in b.syms]
# classify split specializations by demangled name
kinds = {}
for a, n in b.syms:
    d = b.cache.get(n, n)
    if 'whereSeparator' not in d or ' of ' not in d: continue
    if 'KeyPath' in d and 'isNewline' not in d:
        kinds[a] = 'KEYPATH'
    elif 'split(separator:' in d or 'closure #1 (A.Element) -> Swift.Bool in (extension in Swift):Swift.Collection< where A.Element: Swift.Equatable>.split(separator' in d:
        kinds[a] = 'SEPARATOR'
per = collections.defaultdict(collections.Counter)
for t, k in kinds.items():
    for c in calls.get(t, []):
        r = b.sym(c)
        name = str(b.cache.get(r[1], r[1]))
        m = re.search(r'(?:static )?TidyCore\.([A-Za-z]+)\.(?:\([^)]*\) )?(\w+)', name)
        key = (m.group(1), m.group(2)) if m else ('?', name[:60])
        per[key][k] += 1
# functions whose split was inlined: detect the predicate constants in the body
dm = ff_fn.debug_map(b)
ranges = {}
for (mod, base), lst in dm.items():
    for f in lst:
        nm = str(ff_fn.demangle_name(b, f.get("name", "")))
        m = re.search(r'(?:static )?TidyCore\.([A-Za-z]+)\.(\w+)\(', str(nm))
        if m and (m.group(1), m.group(2)) not in ranges:
            ranges[(m.group(1), m.group(2))] = (f["addr"], f["size"])
def inlined_kind(key):
    r = ranges.get(key)
    if not r: return "no binary function"
    a, sz = r
    body = b.data[b.vm2off(a):b.vm2off(a)+sz]
    has85 = b'\x85\x00\x00\x00' in body or b'\x00\x85' in body
    has2028 = b'\x28\x20\x00\x00' in body or b'\xd8\xdf' in body
    if has85 and has2028: return "INLINED isNewline"
    if b'\x0a\x00\x00\x00' in body or b'\xa0\xe0\x00\x00' in body: return "inlined (separator/other)"
    return "inlined? (no newline constants)"
files = sys.argv[1:] or [os.path.join('Sources/TidyCore', f) for f in sorted(os.listdir('Sources/TidyCore')) if f.endswith('.swift')]
for p in files:
    lines = open(p).read().split('\n')
    starts = [(i, m.group(1)) for i, l in enumerate(lines) for m in [re.match(r'\s*(?:@\w+\s+)*(?:public |private |fileprivate |internal |static |nonisolated |@MainActor )*func (\w+)\(', l)] if m]
    for j, l in enumerate(lines):
        if 'split(separator: "\\n"' in l:
            f = [nm for i, nm in starts if i <= j][-1] if starts else '?'
            key = (os.path.basename(p)[:-6], f)
            c = per.get(key)
            print('%-28s %-32s L%-4d %s' % (key[0], f, j+1, ('binary: ' + str(dict(c))) if c else 'binary: ' + inlined_kind(key)))
