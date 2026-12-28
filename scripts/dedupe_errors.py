#!/usr/bin/env python3
"""Dedupe CI errors: unique (file:line:col, message) pairs with counts."""
import re, sys, json
from collections import Counter

log_path = sys.argv[1] if len(sys.argv) > 1 else '/home/z/my-project/ci-logs/0_build.txt'
out_json = sys.argv[2] if len(sys.argv) > 2 else None

err_re = re.compile(r'^\S*Z? (/Users/runner/work/[\w\-]+/[\w\-]+/)?(Sources/[^:]+|Package\.swift):(\d+):(\d+): error: (.+)$')
err_re2 = re.compile(r'^\d{4}-\d{2}-\d{2}T[\d:.]+Z (/Users/runner/work/[\w\-]+/[\w\-]+/)?(Sources/[^:]+|Package\.swift):(\d+):(\d+): error: (.+)$')

pairs = Counter()
msgs = Counter()
files = Counter()
msg_of = {}

with open(log_path, 'r', errors='replace') as f:
    for line in f:
        m = err_re.match(line.strip()) or err_re2.match(line.rstrip('\n'))
        if m:
            _, fpath, ln, col, msg = m.groups()
            key = (fpath, int(ln), int(col))
            pairs[key] += 1
            msgs[msg] += 1
            files[fpath] += 1
            msg_of.setdefault(key, msg)

print(f"Unique error locations: {len(pairs)}")
print(f"Unique messages: {len(msgs)}")
print(f"Files with errors: {len(files)}")
print("\n=== Top 40 messages ===")
for msg, c in msgs.most_common(40):
    print(f"{c:6}  {msg[:140]}")
print("\n=== Files by error count ===")
for f, c in files.most_common():
    print(f"{c:6}  {f}")

if out_json:
    data = [{"file": k[0], "line": k[1], "col": k[2], "count": v, "msg": msg_of[k]} for k, v in sorted(pairs.items())]
    with open(out_json, 'w') as o:
        json.dump(data, o, indent=1)
    print(f"\nwrote {out_json} ({len(data)} unique locations)")
