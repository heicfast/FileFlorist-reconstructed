#!/usr/bin/env python3
"""Demangle the runtime type of a ___swift_instantiateConcreteTypeFromMangledNameV2 call.
Usage: FF_REPO=<repo> python3 -I ff_type.py NAME_ADDR [NAME_ADDR...]  (NAME_ADDR = the x1 of the call)
Embedded symbolic references resolve to bare mangled names (no `_$s` prefix inside), so the
demangler accepts the result when the leading `_$s` is kept once."""
import sys, os, re, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ff_fn
b = ff_fn.Bin(ff_fn.BIN_DEFAULT)
for a in sys.argv[1:]:
    m = b.mangled_name_ref(int(a, 16))
    if not m:
        print(f"{a}: no mangled-name ref"); continue
    t = "_$s" + ff_fn.resolve_mangled(b, m).replace("_$s", "")
    out = subprocess.run([ff_fn._DEM_BIN, "--compact"], input=t.encode("latin-1") + b"\n", capture_output=True).stdout.decode("utf8", "replace").strip()
    tail = int(os.environ.get("FF_TAIL", "0"))
    print(f"{a}: len={len(out)} raw={'YES (undemangled)' if out.startswith('_$s') else 'no'}\n  {out[-tail:] if tail else out}\n")
