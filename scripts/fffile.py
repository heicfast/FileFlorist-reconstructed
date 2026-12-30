#!/usr/bin/env python3
"""File-level function + string inventory for the original File Florist Mach-O.

The stab table (N_SO / N_OSO / N_FUN entries) groups every function by the source
file it was compiled from and carries each function's exact size:
    N_SO  "HistoryView.swift"        (source file, per .o)
    N_OSO "/…/Tidy.build/…/HistoryView.o"
    N_FUN addr _$s…  ; N_FUN size    (start, then the byte size)
    N_STSYM/N_GSYM …                  (static / global data in the same .o)

Usage:
  FF_REPO=<repo> python3 -I scripts/fffile.py <file-substring> [--strings] [--dis 0xADDR] [--funcs]
    (default)  every function of the matching file: address, size, demangled name
    --strings  plus the strings each function references, in address order
    --data     plus the file's static/global data symbols
"""
import sys, os, struct, re, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fffn

STAB_CACHE = "/tmp/ff_stabs.json"


def stabs():
    if os.path.exists(STAB_CACHE):
        try:
            return json.load(open(STAB_CACHE))
        except Exception:
            pass
    data = open(fffn.BIN, "rb").read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    for _ in range(ncmds):
        cmd, cs = struct.unpack_from("<II", data, off)
        if cmd == 0x2:
            symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, off + 8)
        off += cs
    rows = []
    for i in range(nsyms):
        e = symoff + i * 16
        n_strx, n_type, n_sect, n_desc, n_value = struct.unpack_from("<IBBHQ", data, e)
        nm = data[stroff + n_strx:data.index(b"\0", stroff + n_strx)].decode("utf-8", "replace")
        rows.append((n_type, n_value, nm))
    files = {}  # src -> {"oso":…, "funcs":[[addr,size,mangled]], "data":[[addr,mangled]]}
    cur = None
    pending_oso = None
    i = 0
    while i < len(rows):
        t, v, nm = rows[i]
        if t == 0x64:  # N_SO
            if nm and nm.endswith(".swift"):
                cur = files.setdefault(nm, {"oso": [], "funcs": [], "data": []})
                if pending_oso:
                    cur["oso"].append(pending_oso)
            elif nm == "":
                cur = None
        elif t == 0x66:  # N_OSO
            pending_oso = nm
            if cur is not None and nm not in cur["oso"]:
                cur["oso"].append(nm)
        elif t == 0x24 and cur is not None:  # N_FUN
            if i + 1 < len(rows) and rows[i + 1][0] == 0x24:
                size = rows[i + 1][1]
                cur["funcs"].append([v, size, nm])
                i += 1
        elif t in (0x26, 0x20) and cur is not None and v:  # N_STSYM / N_GSYM
            cur["data"].append([v, nm])
        i += 1
    json.dump(files, open(STAB_CACHE, "w"))
    return files


def main():
    args = sys.argv[1:]
    q = [a for a in args if not a.startswith("--")][0]
    want_strings = "--strings" in args
    want_data = "--data" in args
    files = stabs()
    data, segs, sects, syms, dem, binds, stubmap, objcstub, md = fffn.load()
    hits = [k for k in files if q in k]
    if not hits:
        print("no file matches", q); return
    for f in hits:
        info = files[f]
        print(f"##### {f}   ({len(info['funcs'])} functions, {len(info['data'])} data symbols)")
        if info["oso"]:
            print("   .o:", os.path.basename(info["oso"][0]))
        for addr, size, mangled in sorted(info["funcs"]):
            d = re.sub(r"\s+", " ", fffn.demangle(dem, mangled))[:170]
            print(f"0x{addr:x} [{size:5d}]  {d}")
            if want_strings and size:
                try:
                    strs, calls, dis, types, fps = fffn.inventory(addr, mangled, size, {"strings": True})
                except Exception as e:
                    print("     (inventory error:", e, ")"); continue
                seen = set()
                for a, s in strs:
                    if s in ("Tidy/HistoryView.swift",) or re.fullmatch(r"[A-Za-z]+/[A-Za-z0-9_+]+\.swift", s):
                        continue
                    if (a, s) in seen:
                        continue
                    seen.add((a, s))
                    print(f'        "{s}"')
        if want_data:
            for v, nm in sorted(info["data"]):
                print(f"   data 0x{v:x} {fffn.demangle(dem, nm)[:140]}")


if __name__ == "__main__":
    main()
