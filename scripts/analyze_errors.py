#!/usr/bin/env python3
"""Parse Swift compiler error log -> deduped root-cause inventory."""
import re, sys, json
from collections import defaultdict

LOG = sys.argv[1] if len(sys.argv) > 1 else "/tmp/run48/clean.log"
out = {}

# strip timestamps
lines = []
for ln in open(LOG, errors="replace"):
    ln = re.sub(r"^\d{4}-\d{2}-\d{2}T[\d:.]+Z\s*", "", ln.rstrip("\n"))
    lines.append(ln)

# find error lines: file:line:col: error: msg  (carets may be on continuation lines)
err_re = re.compile(r"^(?:/\S*?/)?(Sources/\S+?):(\d+):(\d+):\s*error:\s*(.*)$")
warn_re = re.compile(r"^(?:/\S*?/)?(Sources/\S+?):(\d+):(\d+):\s*warning:\s*(.*)$")

errors = []
warnings = []
for i, ln in enumerate(lines):
    m = err_re.match(ln)
    if m:
        # capture the primary message only (skip note-attached carets)
        errors.append((m.group(1), int(m.group(2)), int(m.group(3)), m.group(4)))
        continue
    m = warn_re.match(ln)
    if m:
        warnings.append((m.group(1), int(m.group(2)), int(m.group(3)), m.group(4)))

print(f"TOTAL error lines: {len(errors)}, warning lines: {len(warnings)}")

# dedupe (file, line, msg)
seen = set()
deduped = []
for e in errors:
    key = (e[0], e[1], e[3])
    if key not in seen:
        seen.add(key)
        deduped.append(e)
print(f"DEDUPED errors: {len(deduped)}")

# group by file
byfile = defaultdict(list)
for e in deduped:
    byfile[e[0]].append(e)

print("\n=== ERRORS BY FILE ===")
for f in sorted(byfile, key=lambda x: -len(byfile[x])):
    print(f"{len(byfile[f]):5d}  {f}")

# group by normalized message
print("\n=== ERRORS BY ROOT CAUSE (normalized) ===")
bycause = defaultdict(int)
for e in deduped:
    msg = re.sub(r"'[^']*'", "'X'", e[3])
    bycause[msg] += 1
for c, n in sorted(bycause.items(), key=lambda x: -x[1]):
    print(f"{n:5d}  {c[:150]}")

# save deduped for the fix pass
json.dump(
    [{"file": e[0], "line": e[1], "col": e[2], "msg": e[3]} for e in deduped],
    open("/home/z/my-project/analysis/run48_errors.json", "w"),
    indent=1,
)
json.dump(
    [{"file": w[0], "line": w[1], "col": w[2], "msg": w[3]} for w in warnings],
    open("/home/z/my-project/analysis/run48_warnings.json", "w"),
    indent=1,
)
print("\nsaved -> analysis/run48_errors.json, run48_warnings.json")
