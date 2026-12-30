"""relptrs.py — resolve the relative function-pointer slots a function references.

Usage: FF_REPO=<repo> python3 -I relptrs.py NAME_REGEX|@0xADDR [ff_fn options]
Every awaited async call to another function (and every @Sendable closure passed to a
generic helper) is reached through `adrp/add; ldp w9, w0, [x8]; sxtw x9, w9; add xN, x9, x8`
and `br xN`: the slot holds an int32 relative to itself. This lists slot -> target.
"""
import sys, os, re, struct, subprocess
sys.path.insert(0, os.path.join(os.environ['FF_REPO'], 'scripts'))
import ff_fn
b = ff_fn.Bin()
out = subprocess.run([sys.executable, '-I', os.path.join(os.environ['FF_REPO'], 'scripts', 'ff_fn.py')] + sys.argv[1:], capture_output=True, text=True).stdout
adrp = {}
for line in out.splitlines():
    if line.startswith('== '):
        adrp = {}; continue
    m = re.match(r'0x([0-9a-f]+): adrp +(x\d+), #0x([0-9a-f]+)', line)
    if m:
        adrp[m.group(2)] = int(m.group(3), 16); continue
    m = re.match(r'0x([0-9a-f]+): add +(x\d+), (x\d+), #0x([0-9a-f]+)', line)
    if m and m.group(3) in adrp:
        slot = adrp[m.group(3)] + int(m.group(4), 16)
        o = b.vm2off(slot)
        if o is None: continue
        rel = struct.unpack_from('<i', b.data, o)[0]
        t = slot + rel
        sec = b.section_of(t)
        if sec and sec[1] == '__text' and b.sym(t):
            s = b.sym(t)
            print(f"0x{m.group(1)}: slot 0x{slot:x} -> 0x{t:x} {ff_fn.swift_demangle(s[1])}"[:250])
