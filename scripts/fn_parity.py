#!/usr/bin/env python3
"""Function-level parity ranking: original binary vs reconstructed sources.

For every BASE function of the Tidy / TidyCore modules in the original binary
(no specializations, closures, witnesses, accessors or metadata thunks), print
the compiled size against the reconstructed source body:

    size   = next symbol address - function address (bytes of arm64 code)
    body   = lines between the source function's braces (0 = one-liner)
    ratio  = size / (body + 1)   -- high ratio with a real size = likely under-decoded

Usage:
    python3 -I fn_parity.py [--min-size 200] [--max N] [--module Tidy|TidyCore]
                           [--json OUT] [--sort ratio|size] [--missing]
    --missing lists only binary functions with NO source candidate at all.
"""
import sys, os, re, json, argparse, bisect

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import ffdis2  # noqa: E402

NOISE = ("specialization", "closure", "partial apply", "outlined", "merged ",
         "witness", "metadata", "descriptor", "variable initialization",
         ".resume", "deinit", "initialization expression", "default argument",
         "thunk", "unmangled suffix", "key path", "unsafeMutableAddressor",
         "Protocol", "extension", ".getter", ".setter", ".modify", "accessor")


def demangled_pair():
    ms = open(os.path.join(ROOT, "analysis/ffmain_symbols.txt"), encoding="utf8", errors="replace").read().split("\n")
    ds = open(os.path.join(ROOT, "analysis/ffmain_demangled.txt"), encoding="utf8", errors="replace").read().split("\n")
    out = {}
    for i, m in enumerate(ms):
        if i < len(ds) and m.startswith("_$s"):
            out.setdefault(m, ds[i].strip())
    return out


def base_functions():
    data, segs, sects, syms = ffdis2.load(ffdis2.BIN_DEFAULT)
    dem = demangled_pair()
    addrs = [s[0] for s in syms]
    # __TEXT,__text bounds
    text = [s for s in sects if s[0] == "__TEXT" and s[1] == "__text"]
    t0, t1 = text[0][2], text[0][2] + text[0][3]
    res = []
    for i, (a, mangled) in enumerate(syms):
        if not (t0 <= a < t1):
            continue
        nxt = syms[i + 1][0] if i + 1 < len(syms) else a
        size = nxt - a
        d = dem.get(mangled)
        if not d:
            continue
        head = d.split(" -> ")[0]
        if not re.match(r"^(static |async |@objc |mutating |nonisolated )*Tidy(Core)?\.[A-Za-z_.\(\) ,:<>\[\]?#]+", head):
            continue
        if any(nz in d for nz in NOISE):
            continue
        if "(" not in head:
            continue
        res.append((a, size, d))
    return res


FUNC_RE = re.compile(r"^(\s*)(?:@[\w\(\):., ]+\s+)*(?:public |private |fileprivate |internal |package |static |class |nonisolated |override |final |mutating |@objc |isolated |distributed |@convention\(\w+\) )*func\s+(`?[A-Za-z_][A-Za-z0-9_]*`?)\s*(?:<[^>{}]*>)?\s*\(")


def param_labels(binary_head):
    """'Tidy.FlightDeck.launch(_: Foundation.URL, to: Swift.String)' -> ['_','to']"""
    i = binary_head.find("(")
    depth, j = 0, i
    for j in range(i, len(binary_head)):
        c = binary_head[j]
        if c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
            if depth == 0:
                break
    inner = binary_head[i + 1:j]
    labels = []
    for part in re.split(r",\s*(?![^(\[]*[)\]])", inner):
        part = part.strip()
        if not part:
            continue
        if ":" in part:
            labels.append(part.split(":")[0].strip())
        else:
            labels.append(part)
    return labels, i, j


def source_funcs(module):
    """[(name, labels, file, line, body_lines, total_lines)] for Sources/<module>."""
    d = os.path.join(ROOT, "Sources", module)
    out = []
    for fn in sorted(os.listdir(d)):
        if not fn.endswith(".swift"):
            continue
        lines = open(os.path.join(d, fn), encoding="utf8").read().split("\n")
        for idx, line in enumerate(lines):
            m = FUNC_RE.match(line)
            if not m:
                continue
            name = m.group(2).strip("`")
            # parameters
            pi = line.find("(", m.end() - 1)
            depth, pe = 0, pi
            for pe in range(pi, len(line)):
                if line[pe] == "(":
                    depth += 1
                elif line[pe] == ")":
                    depth -= 1
                    if depth == 0:
                        break
            inner = line[pi + 1:pe]
            labels = []
            for part in re.split(r",\s*(?![^(\[]*[)\]])", inner):
                p = part.strip()
                if not p or p.startswith("_ ") is False and ":" not in p:
                    if ":" in p:
                        labels.append(p.split(":")[0].strip())
                    elif p:
                        labels.append(p.split()[0] if p else "")
                elif p.startswith("_ "):
                    labels.append("_")
                elif ":" in p:
                    labels.append(p.split(":")[0].strip())
            # body length: brace balance from this line
            depth, end = 0, idx
            started = False
            for k in range(idx, min(idx + 400, len(lines))):
                s = re.sub(r'"(?:[^"\\]|\\.)*"', '""', lines[k])
                s = re.sub(r"//.*", "", s)
                depth += s.count("{") - s.count("}")
                if "{" in s:
                    started = True
                if started and depth <= 0:
                    end = k
                    break
            body = max(0, end - idx - 1) if end > idx else 0
            out.append((name, labels, fn, idx + 1, body, end - idx + 1))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--min-size", type=int, default=200)
    ap.add_argument("--max", type=int, default=0)
    ap.add_argument("--module", default="")
    ap.add_argument("--json", default="")
    ap.add_argument("--sort", default="ratio")
    ap.add_argument("--missing", action="store_true")
    ap.add_argument("--name", default="")
    a = ap.parse_args()
    funcs = base_functions()
    rows, missing = [], []
    by_mod = {}
    for mod in ("Tidy", "TidyCore"):
        by_mod[mod] = source_funcs(mod)
    # type -> files declaring it (for preferring the right candidate)
    decl = {}
    for mod in ("Tidy", "TidyCore"):
        for fn in sorted(os.listdir(os.path.join(ROOT, "Sources", mod))):
            if not fn.endswith(".swift"):
                continue
            for line in open(os.path.join(ROOT, "Sources", mod, fn), encoding="utf8"):
                m = re.match(r"^\s*(?:public |private |fileprivate |internal |final |override |@[\w.]+ )*(?:struct|class|enum|actor|protocol|extension)\s+([A-Za-z_][A-Za-z0-9_]*)", line)
                if m:
                    decl.setdefault(m.group(1), set()).add(fn)
    for addr, size, d in funcs:
        head = d.split(" -> ")[0]
        mod = "TidyCore" if re.match(r"^(static |async |@objc |mutating |nonisolated )*TidyCore\.", head) else "Tidy"
        if a.module and mod != a.module:
            continue
        if a.name and a.name not in d:
            continue
        labels, i, j = param_labels(head)
        owner = head[:i]
        # private / fileprivate names: "Tidy.AppModel.(read in _8EE5…)" -> read
        mpriv = re.match(r"^(.*?)\.\(([A-Za-z_][A-Za-z0-9_]*) in _[0-9A-F]+\)$", owner)
        if mpriv:
            tname, fname = mpriv.group(1), mpriv.group(2)
        else:
            parts = owner.split(".")
            fname = parts[-1]
            tname = ".".join(parts[:-1])
        parts = tname.split(".")
        tshort = parts[-1]
        # strip "(Type in _HASH)" from the owner too
        mts = re.match(r"^(.*)\(([A-Za-z_][A-Za-z0-9_]*) in _[0-9A-F]+\)$", tname)
        if mts:
            tshort = mts.group(2)
        mts2 = re.match(r"^Tidy\(([A-Za-z_][A-Za-z0-9_]*) in _[0-9A-F]+\)$", tname)
        if mts2:
            tshort = mts2.group(1)
        cands = [f for f in by_mod[mod] if f[0] == fname]
        exact = [f for f in cands if f[1] == labels]
        pick = exact or cands
        if pick and tshort in decl:
            pref = [f for f in pick if f[2] in decl[tshort]]
            if pref:
                pick = pref
        row = dict(addr="0x%x" % addr, size=size, module=mod, name=d[:160], short=fname, type=tshort,
                   labels=labels, candidates=[(f[2], f[3], f[4]) for f in pick[:4]],
                   n_cands=len(cands), exact=bool(exact))
        if not pick:
            missing.append(row)
        else:
            best = max(pick, key=lambda f: f[4])
            row["src"] = "%s:%d" % (best[2], best[3])
            row["body"] = best[4]
            row["ratio"] = round(size / (best[4] + 1), 1)
            rows.append(row)
    if a.missing:
        for r in sorted(missing, key=lambda r: -r["size"]):
            print("MISSING %s %6d  %-8s %s" % (r["addr"], r["size"], r["module"], r["name"][:150]))
        print("[%d missing of %d base functions]" % (len(missing), len(funcs)))
        return
    if a.sort == "size":
        rows.sort(key=lambda r: -r["size"])
    else:
        rows.sort(key=lambda r: -r["ratio"])
    tot_size = sum(r["size"] for r in rows)
    tot_body = sum(r["body"] for r in rows)
    print("# %d base functions with source; %d missing; total bytes %d; total body lines %d (avg %.1f B/line)" % (
        len(rows), len(missing), tot_size, tot_body, tot_size / max(1, tot_body)))
    n = 0
    for r in rows:
        if r["size"] < a.min_size:
            continue
        print("%s %6d  r=%-6s %-8s %-28s %s" % (r["addr"], r["size"], r["ratio"], r["module"], r["src"], r["name"][:110]))
        n += 1
        if a.max and n >= a.max:
            break
    if a.json:
        json.dump(dict(rows=rows, missing=missing), open(a.json, "w"), indent=1)
        print("json ->", a.json)


if __name__ == "__main__":
    main()
