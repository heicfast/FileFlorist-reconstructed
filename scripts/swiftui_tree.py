#!/usr/bin/env python3
"""Pretty-print a SwiftUI _symbolic view-tree mangle into a readable tree.
Usage: echo '<mangled>' | python3 scripts/swiftui_tree.py   (reads stdin lines)
"""
import sys, re, subprocess

DEM = "/tmp/tcdl/toolchain-pkg/usr/bin/swift-demangle"


def simplify(name):
    """Collapse SwiftUI modifiers into a compact chain form."""
    return name


def build_tree(s, i=0):
    """Parse a demangled generic-apply tree `Type<A, B>` into nested lists."""
    # find the root identifier up to first '<'
    m = re.match(r"([^<(,]+)\s*(\(|<)", s[i:])
    if not m:
        return None
    root = m.group(1).strip()
    j = i + m.end()
    if m.group(2) == "(":
        # function type — just consume to matching ')'
        depth = 1
        while depth:
            if s[j] == "(":
                depth += 1
            elif s[j] == ")":
                depth -= 1
            j += 1
        return (root, [])
    children = []
    while True:
        # read a child until top-level comma or '>'
        start = j
        depth = 0
        while j < len(s):
            if s[j] in "(<":
                depth += 1
            elif s[j] in ")>":
                if depth == 0:
                    break
                depth -= 1
            elif s[j] == "," and depth == 0:
                break
            j += 1
        child_s = s[start:j].strip()
        if child_s:
            children.append(build_tree(child_s, 0) if ("<" in child_s) else child_s)
        if j < len(s) and s[j] == ",":
            j += 1
            continue
        if j < len(s) and s[j] == ">":
            j += 1
            break
    return (root, children)


def render(node, indent=0, key=None):
    pad = "  " * indent
    if isinstance(node, str):
        n = node.replace("<<opaque return type of ", "").replace(" -> some>>.0", "^")
        n = n.replace("SwiftUI.", "").replace("TidyCore.", "")
        n = n.replace("(extension in SwiftUI):SwiftUI.", "")
        n = n.replace("(extension in SwiftUI):", "")
        print(f"{pad}{n}")
        return
    root, children = node
    root = root.replace("SwiftUI.", "").replace("(extension in SwiftUI):", "")
    tag = f" [{key}]" if key else ""
    print(f"{pad}{root}{tag}")
    keys = None
    if root.startswith("TupleView"):
        keys = []
    for k, c in enumerate(children):
        render(c, indent + 1)


def main():
    mangled = sys.stdin.read().strip().split("\n")[0]
    p = subprocess.run([DEM], input=mangled, capture_output=True, text=True)
    dem = p.stdout.strip()
    dem = dem.split(" : ")[0]  # strip ' : some'
    # find the outermost generic tree
    tree = build_tree(dem)
    if tree:
        render(tree)
    else:
        print(dem)


if __name__ == "__main__":
    main()
