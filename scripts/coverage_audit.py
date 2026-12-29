#!/usr/bin/env python3
"""Per-source-file declaration coverage: original named declarations (from the Mach-O
debug-map stabs, read in symbol-table order so every symbol is attributed to its .o)
vs what the reconstructed Sources/<Module>/<File>.swift declares.

Usage: FF_REPO=<repo> python3 -I coverage_audit.py [--module M] [--file Base]
          [--all] [--quiet] [--md OUT.md] [--bin PATH]
Prints files that have gaps (or all with --all).

Evidence chain:
  * N_STAB entries: OSO (.o path, value=mtime) followed by that object's N_FUN/N_STSYM/
    N_GSYM… entries (value = final address) — the debug map. Read in nlist file order.
  * Name demangling via the line-parallel analysis/ffmain_symbols.txt <-> demangled cache.
"""
import os, re, sys, struct, collections

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.environ.get("FF_REPO") or os.path.dirname(HERE)
AN = os.path.join(ROOT, "analysis")
BIN_DEFAULT = os.path.join(ROOT, "analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist")

SKIP_RE = re.compile(
    r"specialization|implicit closure|closure #|implicit |^_\$s|outlined|merged |"
    r"protocol witness|value witness|variable initialization expression|"
    r"key path|destructive import|reabstraction thunk|dispatch thunk|"
    r"partial apply|thunk for|lazy variable initializer cache|once |"
    r"__derived_enum_equals|operator function|unsafeMutableAddressor|"
    r"property wrapper backing|property wrapper initializer|"
    r"apping|\.lazy\.|descriptor for |cache for |accessor getter|"
    r"variable initializer|dynamic replacement|dependency entry|metadata"
)
OUR_MODULES = ("Tidy.", "TidyCore.", "FloristWidget", "FloristBadges", "FloristReader")
ACC = ("getter", "setter", "modify", "unsafeMutableAddressor", "unsafeMutableWasModified", "initialize", "didSet")

def read_nlist(binpath):
    data = open(binpath, "rb").read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    symoff = nsyms = stroff = 0
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == 0x2:
            symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, off + 8)
        off += cmdsize
    out = []
    for i in range(nsyms):
        e = symoff + i * 16
        n_strx, n_type, n_sect, n_desc, n_value = struct.unpack_from("<IBBHQ", data, e)
        end = data.find(b"\0", stroff + n_strx)
        name = data[stroff + n_strx:end].decode("utf8", "replace")
        out.append((n_type, n_sect, n_desc, n_value, name))
    return out

def load_cache():
    d = {}
    ms = open(os.path.join(AN, "ffmain_symbols.txt"), encoding="utf8", errors="replace").read().split("\n")
    ds = open(os.path.join(AN, "ffmain_demangled.txt"), encoding="utf8", errors="replace").read().split("\n")
    for m, x in zip(ms, ds):
        if m and not m.endswith(".o") and m not in d:
            d[m] = x
    return d

def debug_map(binpath, cache):
    """-> OrderedDict[(module, base)] -> [(addr, size, demangled, stab)] in nlist order.

    Debug-map layout (ObjectFileMachO): N_SO dir, N_SO file, N_OSO <path>; then per
    symbol N_BNSYM, N_FUN <mangled,addr>, N_FUN <no name, end-addr>; N_GSYM for
    globals; N_STSYM for file-statics. All carry the FINAL address in the linked binary.
    """
    groups = collections.OrderedDict()
    cur = None
    pending = None   # (addr, name) awaiting its end marker
    for n_type, n_sect, n_desc, n_value, name in read_nlist(binpath):
        if n_type == 0x66:                       # N_OSO
            base = os.path.basename(name)[:-2] if name.endswith(".o") else os.path.basename(name)
            mm = re.search(r"/Release/([A-Za-z]+)-[a-z]\.build/", name)
            cur = (mm.group(1) if mm else None, base)
            groups.setdefault(cur, [])
            pending = None
            continue
        if cur is None:
            continue
        if n_type == 0x24:                       # N_FUN
            if name:
                pending = (n_value, name)
            elif pending:
                a, nm = pending
                groups[cur].append((a, n_value, cache.get(nm, nm), "FUN"))   # unnamed N_FUN carries the function size
                pending = None
        elif n_type == 0x20 and name:            # N_GSYM
            groups[cur].append((n_value, 0, cache.get(name, name), "GSYM"))
        elif n_type == 0x26 and name:            # N_STSYM
            groups[cur].append((n_value, 0, cache.get(name, name), "STSYM"))
    return groups

def split_path(d):
    s = d.split(" with unmangled suffix")[0].strip()
    cut = len(s)
    for tok in ("(", " -> ", " : "):
        i = s.find(tok)
        if i >= 0:
            cut = min(cut, i)
    path = s[:cut]
    if not re.fullmatch(r"[A-Za-z_][\w.]*", path):
        return None
    parts = path.split(".")
    kind = "func"
    if parts[-1] in ACC:
        kind = parts[-1]
        parts = parts[:-1]
    if len(parts) < 2:
        return None
    member = parts[-1]
    typ = ".".join(parts[:-1])
    if not typ.startswith(OUR_MODULES) or not member.isidentifier():
        return None
    return typ, member, kind

SYNTH = {"hash", "hashValue", "encode", "rawValue", "deinit", "__deallocating_deinit", "unownedExecutor"}   # makeBody (ButtonStyle) and updateNSView (NSViewRepresentable) are REAL declarations
SYNTH_ENV = os.environ.get("FF_SYNTH") == "1"

def named_decls(d):
    if not d or SKIP_RE.search(d):
        return None
    r = split_path(d)
    if not r:
        return None
    typ, member, kind = r
    if member in SYNTH and not SYNTH_ENV:
        return None   # compiler-synthesized (Hashable/Codable/enum raw values/class deinit / NSViewRepresentable plumbing)
    if member in ("init", "__allocating_init", "__deinit", "__deallocating_deinit", "__coding_nonesuch") or member.startswith("__"):
        return None
    return typ, member, kind

def find_body(text, name):
    out = []
    for m in re.finditer(r"\b(?:struct|class|enum|actor|protocol|extension)\s+" + re.escape(name) + r"\b(?!\s*::)", text):
        i = text.find("{", m.end())
        if i < 0:
            continue
        depth = 0
        k = i
        while k < len(text):
            c = text[k]
            if c == "{":
                depth += 1
            elif c == "}":
                depth -= 1
                if depth == 0:
                    break
            k += 1
        out.append(text[i:k + 1])
    return "\n".join(out)

def decl_in(body, member, kind):
    if kind == "func":
        if member == "subscript":
            return re.search(r"\bsubscript\b", body) is not None
        return re.search(r"\bfunc\s+" + re.escape(member) + r"\b", body) is not None
    return re.search(r"\b(?:var|let)\s+" + re.escape(member) + r"\b", body) is not None

def type_body(text, typ):
    body = text
    for p in typ.split(".")[1:]:
        body = find_body(body, p)
        if not body:
            return None
    return body

def classify(own, others, typ, member, kind):
    if own is not None:
        b = type_body(own, typ)
        if b and decl_in(b, member, kind):
            return "strict"
        if re.search(r"\b(?:func|var|let)\s+" + re.escape(member) + r"\b", own):
            return "loose"
    for other in others:
        b = type_body(other, typ)
        if b and decl_in(b, member, kind):
            return "moved"
    return "MISSING"

def main():
    argv = sys.argv[1:]
    def opt(k, default=None):
        return argv[argv.index(k) + 1] if k in argv else default
    want_mod = opt("--module"); want_file = opt("--file")
    show_all = "--all" in argv; quiet = "--quiet" in argv
    binpath = opt("--bin", BIN_DEFAULT)
    groups = debug_map(binpath, load_cache())
    texts = {}
    for modname in ("Tidy", "TidyCore", "FloristWidgets", "FloristWidgetFace", "FloristBadges", "FloristReader"):
        d = os.path.join(ROOT, "Sources", modname)
        texts[modname] = {}
        if os.path.isdir(d):
            for fn in os.listdir(d):
                if fn.endswith(".swift"):
                    texts[modname][fn[:-6]] = open(os.path.join(d, fn), encoding="utf8", errors="replace").read()
    rows = []
    seen = set()
    for (mod, base), symlist in groups.items():
        key = (mod, base)
        modname = "TidyCore" if (mod or "").startswith("TidyCore") else "Tidy" if (mod or "").startswith("Tidy") else \
            "TidyCore" if base in texts["TidyCore"] else "Tidy" if base in texts["Tidy"] else None
        if modname is None:
            continue
        if want_mod and want_mod != modname:
            continue
        if want_file and want_file != base:
            continue
        tmap = texts[modname]
        own = tmap.get(base)
        others = [t for b, t in tmap.items() if b != base]
        decls = collections.OrderedDict()
        for addr, size, d, stab in symlist:
            r = named_decls(d)
            if not r:
                continue
            typ, member, kind = r
            if stab != "FUN" and kind == "func":
                continue   # a data symbol carrying a func type (e.g. a stored closure) — not a declaration
            decls.setdefault((typ, member), (set(), addr))
            decls[(typ, member)][0].add(kind)
        res = {"strict": 0, "loose": 0, "moved": 0, "MISSING": []}
        for (typ, member), (kinds, addr) in decls.items():
            kind = "func" if "func" in kinds else "var"
            c = classify(own, others, typ, member, kind)
            if c == "MISSING":
                res["MISSING"].append((typ, member, sorted(kinds), addr))
            else:
                res[c] += 1
        rows.append((modname, base, len(symlist), len(decls), res, own is None))
    rows.sort(key=lambda r: -len(r[4]["MISSING"]))
    for modname, base, nsym, ndecl, res, nofile in rows:
        missing = res["MISSING"]
        if not missing and not show_all:
            continue
        present = res["strict"] + res["loose"]
        pct = (100.0 * present / ndecl) if ndecl else 100.0
        if not quiet or missing:
            print(f"{modname:9s} {base:22s} syms={nsym:5d} decls={ndecl:4d} strict={res['strict']:4d} loose={res['loose']:3d} moved={res['moved']:3d} missing={len(missing):3d} ({pct:5.1f}%) {'NOFILE' if nofile else 'ok'}")
        for typ, member, kinds, addr in missing:
            print(f"      MISSING  {member:40s} in {typ:36s} [{','.join(kinds)}] @0x{addr:x}")
    out = opt("--md")
    if out:
        with open(out, "w", encoding="utf8") as f:
            f.write("# Coverage audit — original named declarations (debug-map stabs) vs reconstructed sources\n\n")
            f.write("| Module | File | Symbols | Named decls | strict | loose | moved | MISSING | Coverage |\n|---|---|---|---|---|---|---|---|---|\n")
            for modname, base, nsym, ndecl, res, nofile in rows:
                present = res["strict"] + res["loose"]
                pct = (100.0 * present / ndecl) if ndecl else 100.0
                f.write(f"| {modname} | {base} | {nsym} | {ndecl} | {res['strict']} | {res['loose']} | {res['moved']} | {len(res['MISSING'])} | {pct:.1f}% |\n")
                for typ, member, kinds, addr in res["MISSING"]:
                    f.write(f"    - `{member}` in `{typ}` [{','.join(kinds)}] @0x{addr:x}\n")
    tot_d = sum(r[3] for r in rows); tot_p = sum(r[4]["strict"] + r[4]["loose"] for r in rows)
    print(f"[total] files={len(rows)} decls={tot_d} present(same file)={tot_p} ({100.0*tot_p/tot_d:.1f}%) moved={sum(r[4]['moved'] for r in rows)} missing={sum(len(r[4]['MISSING']) for r in rows)} files_with_missing={sum(1 for r in rows if r[4]['MISSING'])}")

if __name__ == "__main__":
    main()
