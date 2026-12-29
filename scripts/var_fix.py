#!/usr/bin/env python3
"""Apply the let/var differences reported by var_parity.py to the source:
each stored property flagged `var` (bit 1 of its FieldRecord flags) in the
binary but declared `let` in the reconstruction becomes `var`, and vice versa.

Usage: python3 -I var_parity.py --json /tmp/var_parity.json
       python3 -I var_fix.py /tmp/var_parity.json TidyCore          # module prefix filter
"""
import sys, re, json, os, collections

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
KW = r"(?:public|private|fileprivate|internal|package|static|final|lazy|weak|override|dynamic|@objc|nonisolated|nonisolated\(unsafe\))"


def flip(line, name, to):
    pat = re.compile(r"^(\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:%s\s+)*)(let|var)(\s+%s\b)" % (KW, re.escape(name)))
    m = pat.match(line)
    if not m:
        return None
    if m.group(2) == to:
        return line
    return line[:m.start(2)] + to + line[m.end(2):]


def main():
    report = json.load(open(sys.argv[1]))
    module = sys.argv[2] if len(sys.argv) > 2 else None
    by_file = collections.defaultdict(list)
    for kind, tname, field, want, where in report:
        if kind != "mismatch":
            continue
        if module and not tname.startswith(module):
            continue
        m = re.search(r"(\S+\.swift):(\d+)\s*$", where)
        if not m:
            print("no location for", tname, field)
            continue
        by_file[m.group(1)].append((int(m.group(2)), field, want, tname))
    changed = failed = 0
    for path, items in by_file.items():
        full = os.path.join(ROOT, path)
        lines = open(full, encoding="utf8").read().split("\n")
        dirty = False
        for lineno, field, want, tname in items:
            new = flip(lines[lineno - 1], field, want)
            if new is None:
                # observable backing `_name`: try the bare name
                new = flip(lines[lineno - 1], field.lstrip("_"), want) if field.startswith("_") else None
            if new is None:
                failed += 1
                print("SKIP %s:%d %s (binary %s) | %s" % (path, lineno, field, want, lines[lineno - 1].strip()[:80]))
                continue
            if new != lines[lineno - 1]:
                lines[lineno - 1] = new
                changed += 1
                dirty = True
        if dirty:
            open(full, "w", encoding="utf8").write("\n".join(lines))
    print("flipped %d declarations, %d skipped" % (changed, failed))


if __name__ == "__main__":
    main()
