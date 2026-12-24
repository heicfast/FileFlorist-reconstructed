#!/usr/bin/env python3
"""Generate Swift stub modules from the original binary's demangled GOT imports.

Reads /tmp/got_demangled.txt (one demangled symbol per line, aligned with
/tmp/got_syms.txt) and emits one stub .swift file per module into
/tmp/stubs/<Module>/module.swift with:
  - classes (incl. ObjC __C.* classes) with their methods/inits/properties
  - structs/enums/protocols with requirements
  - global functions and properties
Everything is declared `open`/`public` with bodies `fatalError()` and
properties computed from fatalError, so typechecking works.
"""
import re, os, json
from collections import defaultdict

DEM = "/tmp/got_demangled.txt"
SYMS = "/tmp/got_syms.txt"
OUT = "/tmp/stubs"

dem = open(DEM, errors="replace").read().split("\n")
syms = open(SYMS).read().split("\n")
assert len(dem) == len(syms), (len(dem), len(syms))

# ---- demangled-name parsing -------------------------------------------------
IDENT = r"[A-Za-z_][A-Za-z0-9_]*"

def parse_type(s):
    return s  # types kept as text; cleaned below

decls = []  # (module, kind, owner, name, signature_text)

SKIP_PAT = re.compile(
    r"^(protocol descriptor|protocol conformance descriptor|type metadata|"
    r"reflection metadata|associated conformance|associated type descriptor|"
    r"base witness table|lazy protocol witness|method descriptor|value witness|"
    r"getEnumTag|storeEnumTag|destructive|initializeBuffer|assignWith|"
    r"outlined|merge|__swift|_swift|dispatch thunk|partial apply|reabstraction|"
    r"function signature specialization|async function pointer|"
    r"\(\d+\) |shared|__DATA|nominal type descriptor|property descriptor for .* protocol|"
    r"metaclass|ObjC metadata|one-time initialization|enum case|"
    r"reflection metadata associated|direct field offset|variable initialization expression)"
)

for i, line in enumerate(dem):
    line = line.strip()
    if not line or SKIP_PAT.match(line):
        continue
    # generic specializations / closures referencing known things: skip raw
    if line.startswith("generic specialization"):
        continue

    # protocol requirement "Mod.Type.method(...) -> X" possibly with " requirement" suffix
    m = re.match(rf"^(?:\w[\w.]*\.)?({IDENT})\.({IDENT})(\.({IDENT}))?\((.*)\)\s*(->\s*(.+?))?\s*(requirement)?$", line)
    # too fuzzy; use a lighter strategy below
    decls.append(line)

print(f"usable demangled lines: {len(decls)}")
json.dump(decls, open("/tmp/usable_decls.json", "w"))
