#!/usr/bin/env python3
"""Bulk mechanical fixer for the agent-era scaffolds in Sources/Tidy:
- `name = name` self-assignments inside inits -> `self.name = name`
- `let` fields that are assigned in inits stay `let` but with self.
- scaffold string-typed fields that fieldmd proves otherwise are left to manual fixes.
Usage: fix_scaffolds.py [file...]
"""
import re
import sys
import os

def fix(path):
    t = open(path).read()
    orig = t
    # self-assignment fix: `word = word` at statement level (not `self.x = x`, not `a == a`)
    # capture statement `    name = name\n` where name is a plain identifier
    def sub(m):
        indent, name = m.group(1), m.group(2)
        return f"{indent}self.{name} = {name}\n"
    t = re.sub(r'(?m)^([ \t]+)([A-Za-z_][A-Za-z0-9_]*) = \2\n', sub, t)
    if t != orig:
        open(path, 'w').write(t)
        print("fixed", path)
    else:
        print("no-change", path)

files = sys.argv[1:]
if not files:
    base = 'Sources/Tidy'
    files = [os.path.join(base, f) for f in sorted(os.listdir(base)) if f.endswith('.swift')]
for f in files:
    fix(f)
