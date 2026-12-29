#!/usr/bin/env python3
"""Compact call/constant summary for the functions of one .o from a ff_fn.py dump (stdin or file).
Usage: python3 -I ff_fn.py 'regex' --max N > dump.txt ; python3 -I ff_summ.py dump.txt [start-addr end-addr]"""
import re, sys
lines = open(sys.argv[1]).read().split("\n") if len(sys.argv) > 1 and not sys.argv[1] == "-" else sys.stdin.read().split("\n")
NOISE = re.compile(r"swift_release|swift_retain|swift_bridgeObject|outlined init|outlined destroy|outlined copy|"
                  r"beginAccess|endAccess|isUniquelyReferenced|createNewBuffer|_swift_allocObject|_swift_allocInit|"
                  r"lazy protocol witness table accessor|merged lazy protocol|protocol witness table for|"
                  r"_swift_storeEnumTagMultiPayload|_swift_getEnumTagSinglePayload|__chkstk|swift_task_|Task|swift_future|"
                  r"Registrar|direct field offset|_swift distrib|swift_wait|swift_dealloc|swift_slowDealloc|"
                  r"_swift_stdlib|swift_getSingleton|Collections|_StringObject|ArrayStorage|swift_endCull|swift_beginCull|"
                  r"unownedExecutor|_swift_Concurrency|swift_terminate|_dispatch|swift_class_getSingleton|objc_|swift_unknownObjectRelease|swift_unknownObjectRetain")
cur = None
adrp = {}
for l in lines:
    m0 = re.match(r"^0x([0-9a-f]+): adrp\s+(x\d+), #0x([0-9a-f]+)", l)
    if m0: adrp[m0.group(2)] = int(m0.group(3), 16); continue
    m0 = re.match(r"^0x([0-9a-f]+): add\s+(x\d+), (x\d+), #0x([0-9a-f]+)", l)
    if m0 and m0.group(3) in adrp and m0.group(2) == m0.group(3):
        adrp[m0.group(2)] += int(m0.group(4), 16); continue
    if l.startswith("== "):
        print("\n" + l[:230]); cur = None; continue
    m = re.match(r"^0x([0-9a-f]+): (\w+)\s+(.*)$", l)
    if not m:
        if ";; type" in l: print("      " + l.strip()[:300])
        continue
    a, ins, rest = int(m.group(1), 16), m.group(2), m.group(3)
    if ins in ("bl", "blr", "b") and not ("b." in ins) and "#" in rest:
        t = re.sub(r"\s+", " ", rest)
        if "getKeyPath" in t or "getMetadata" in t or "instantiateConcreteType" in t or "type metadata accessor" in t:
            for r_ in ("x0", "x1"):
                if r_ in adrp and adrp[r_] >= 0x100600000:
                    t += f"   <{r_}=0x{adrp[r_]:x}>"
        if NOISE.search(t): continue
        if ins == "b" and "->" not in t and "#0x1000" in t: 
            # local branch within the function — skip
            continue
        print(f"  {a:x}: {ins:3s} {t[:230]}")
    elif "->" in l or ";;" in l:
        t = re.sub(r"\s+", " ", l.split(":", 1)[1])
        if NOISE.search(t) or re.search(r"LINE \d+ in", t): continue
        print(f"  {a:x}: {t[:230]}")
