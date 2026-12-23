#!/usr/bin/env python3
"""Inventory top-level declarations in Swift files (brace-balanced block parser).

Usage: python3 swift_decls.py <file.swift>  → prints "KIND NAME lines"
       or as a module: parse_decls(text) -> [dict]
"""
import re, sys


def parse_decls(text):
    """Return list of top-level blocks: {kind, name, start_line, end_line, text}"""
    lines = text.split("\n")
    decls = []
    i = 0
    n = len(lines)

    def strip_comment(line):
        # naive: full-line comments
        s = line.strip()
        if s.startswith("//"):
            return ""
        return s

    while i < n:
        line = lines[i]
        s = line.strip()
        # skip blanks and comments
        if not s or s.startswith("//") or s.startswith("/*"):
            i += 1
            continue
        mm = re.match(r"^((?:public |private |internal |fileprivate |open |final |required |convenience |static |@MainActor |@available\([^)]*\) |@objc |@discardableResult |@Sendable )*)(struct|enum|class|extension|actor|protocol|func|typealias|import)\s+([A-Za-z_][A-Za-z0-9_\.]*)?", s)
        if mm:
            kind = mm.group(2)
            name = mm.group(3) or ""
            # attach preceding contiguous comment lines (doc comments)
            start = i
            while start > 0:
                prev = lines[start - 1].strip()
                if prev.startswith("//") or prev.startswith("/*") or prev.startswith("*") or prev.endswith("*/"):
                    start -= 1
                else:
                    break
            # find block extent: track braces from this line to its close
            depth = 0
            opened = False
            j = i
            while j < n:
                lj = lines[j]
                # strip string literals & char literals crudely for brace counting
                clean = re.sub(r'"(?:[^"\\]|\\.)*"', '""', lj)
                clean = re.sub(r"'(?:[^'\\]|\\.)*'", "''", clean)
                # remove line comments
                k = clean.find("//")
                if k >= 0:
                    clean = clean[:k]
                depth += clean.count("{") - clean.count("}")
                if "{" in clean:
                    opened = True
                if opened and depth <= 0:
                    break
                if not opened and (clean.endswith(";") or re.match(r"^(import|typealias)\b", clean)):
                    break
                if not opened and j > i and re.match(r"^(public |private |internal |fileprivate |final |struct|enum|class|extension|actor|protocol|func|typealias|import|let|var|@|//)", lines[j].strip()):
                    # decl without body ended at previous line
                    j -= 1
                    break
                j += 1
            decls.append({"kind": kind, "name": name, "start": start, "end": j,
                          "text": "\n".join(lines[start:j + 1])})
            i = j + 1
        else:
            # attribute lines (@MainActor, @objc, doc comments precede decls) — attach to next
            i += 1
    return decls


def main():
    path = sys.argv[1]
    text = open(path).read()
    for d in parse_decls(text):
        print(f"{d['kind']:10s} {d['name']:40s} lines {d['start']+1}-{d['end']+1}")


if __name__ == "__main__":
    main()
