#!/usr/bin/env python3
"""Generate Swift stub declarations from demangled GOT-import signatures.

Input:  /tmp/got_demangled.txt (aligned with /tmp/got_syms.txt)
Output: per-module decl drafts under /tmp/gen_stubs/<Module>.swift

Handles the common demangled shapes:
  Mod.Type.member : T                          (stored/computed property)
  Mod.Type.member.getter : T / .setter / .modify
  Mod.Type.member(args) -> R                   (instance method)
  static Mod.Type.member(args) -> R            (static method)
  (extension in Mod):Mod.Type.member(args) -> R
  Mod.Type.init(args) -> Mod.Type              (initializer)
  Mod.Type.Sub.member(...)                     (nested types)
  Mod.Protocol.method(...) ... requirement
Types are rewritten: Swift.X -> X, Module.Type -> Type, __C.X -> X,
Foundation.URL -> URL etc.; unresolvable parts become a placeholder that
still typechecks (Any-ish) is NOT used — we keep the text and let the
stub build errors guide manual fixes.
"""
import re, os
from collections import defaultdict

DEM = "/tmp/got_demangled.txt"
OUT = "/tmp/gen_stubs"
os.makedirs(OUT, exist_ok=True)

lines = open(DEM, errors="replace").read().split("\n")

SKIP_SUBSTRINGS = [
    "protocol descriptor", "protocol conformance descriptor", "type metadata",
    "reflection metadata", "associated conformance", "associated type descriptor",
    "base witness table", "lazy protocol witness", "method descriptor", "value witness",
    "getEnumTag", "storeEnumTag", "destructive", "initializeBuffer", "assignWith",
    "outlined", "__swift", "_swift", "dispatch thunk", "partial apply", "reabstraction",
    "function signature specialization", "async function pointer",
    "metaclass", "ObjC metadata", "one-time initialization", "enum case for",
    "direct field offset", "variable initialization expression", "property descriptor for static",
    "generic specialization", "merged global", "mapped local", "__DATA", "__IVARS", "__METACLASS",
    "nominal type descriptor", "type metadata completion", "full type metadata",
    "coroutine", "outlined copy", "outlined destroy", "outlined init",
]

def is_noise(line):
    return any(s in line for s in SKIP_SUBSTRINGS)

IDENT = r"[A-Za-z_][A-Za-z0-9_]*"
TYPEQ = r"[A-Za-z_][A-Za-z0-9_.<>?\[\] :,()#@]+"

# owner path: Mod.Type or Mod.Type.Sub... possibly "static (extension in Mod):Mod.Type"
meth = re.compile(
    rf"^(?P<static>static )?(?:\(extension in (?P<ext>{IDENT})\):)?"
    rf"(?P<owner>(?:{IDENT})\.(?:{IDENT}\.)+)"
    rf"(?P<name>{IDENT})"
    rf"(?:\.(?P<acc>getter|setter|modify|unsafeMutableAddressor|willSet|didSet))?"
    rf"(?:\((?P<args>.*)\))?"
    rf"\s*(?:(?P<arrow>->)\s*(?P<ret>{TYPEQ}))?"
    rf"(?:\s+(?P<req>requirement))?$"
)

# simplify a type string
def simplify(t):
    if t is None:
        return None
    t = t.strip().rstrip(" requirement")
    t = re.sub(r"\bSwift\.", "", t)
    t = re.sub(r"\bFoundationEssentials\.", "", t)
    t = t.replace("__C.", "")
    t = re.sub(r"\bFoundation\.", "", t)
    return t.strip()

decls = defaultdict(lambda: {"types": {}, "methods": [], "props": [], "inits": [], "globals": [], "protocol_reqs": []})

n_parsed = n_skipped = 0
for raw in lines:
    line = raw.strip()
    if not line or is_noise(line):
        n_skipped += 1
        continue
    m = meth.match(line)
    if not m:
        n_skipped += 1
        continue
    n_parsed += 1
    static = bool(m.group("static"))
    owner = m.group("owner").rstrip(".")
    ext = m.group("ext")
    name = m.group("name")
    acc = m.group("acc")
    args = m.group("args")
    ret = simplify(m.group("ret"))
    req = bool(m.group("req"))
    parts = owner.split(".")
    module, path = parts[0], parts[1:]
    d = decls[module]
    key = ".".join(path)
    # property (has accessor or no parens)
    if args is None:
        entry = (key, name, ret, static, acc)
        if req:
            d["protocol_reqs"].append(entry)
        else:
            d["props"].append(entry)
    elif name == "init" or name.startswith("__allocating_init"):
        d["inits"].append((key, simplify(args), ret, static))
    else:
        d["methods"].append((key, name, simplify(args), ret, static, req))

print(f"parsed {n_parsed}, skipped {n_skipped}")
for module, d in decls.items():
    with open(f"{OUT}/{module}.swift.gen", "w") as f:
        f.write(f"// GENERATED STUB DRAFT for {module} — signatures from original GOT imports\n")
        f.write(f"// props: {len(d['props'])}, methods: {len(d['methods'])}, inits: {len(d['inits'])}, reqs: {len(d['protocol_reqs'])}\n\n")
        for key, name, ret, static, acc in d["props"]:
            f.write(f"// PROP {'static ' if static else ''}{key}.{name} : {ret} [{acc}]\n")
        for key, name, args, ret, static, req in d["methods"]:
            f.write(f"// METHOD {'static ' if static else ''}{key}.{name}({args}) -> {ret}{' requirement' if req else ''}\n")
        for key, args, ret, static in d["inits"]:
            f.write(f"// INIT {'static ' if static else ''}{key}.init({args}) -> {ret}\n")
print("drafts written to", OUT)
