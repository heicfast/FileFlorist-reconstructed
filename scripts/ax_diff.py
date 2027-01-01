#!/usr/bin/env python3
"""Per-stage diff of the AX element dumps (original vs rebuilt).

Usage: python3 -I scripts/ax_diff.py <stages-dir> [stage-substring] [--frames]

Each stage has `original-<name>-elements.txt` and `rebuilt-<name>-elements.txt`
(lines of `TYPE | title | desc | value | x,y,w,h | enabled`). The values
(title/description/value text) are compared as multisets per window; lines
only in one side are printed. With --frames, elements whose text matches but
whose frame moved by more than 2 px are listed too.
"""
import sys
from collections import Counter
from pathlib import Path


def parse(path):
    windows = []
    cur = None
    for line in path.read_text(errors="replace").splitlines():
        if line.startswith("-- window"):
            cur = {"name": line.strip(), "texts": Counter(), "frames": {}}
            windows.append(cur)
            continue
        parts = [p.strip() for p in line.split("|")]
        if cur is None or len(parts) < 6:
            continue
        typ, title, desc, value, frame = parts[0], parts[1], parts[2], parts[3], parts[4]
        text = " / ".join(t for t in (title, desc, value) if t)
        key = f"{typ} | {text}" if text else typ
        cur["texts"][key] += 1
        cur["frames"].setdefault(key, []).append(frame)
    return windows


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    base = Path(args[0])
    needle = args[1] if len(args) > 1 else ""
    show_frames = "--frames" in sys.argv
    names = sorted({p.name.split("-", 1)[1].replace("-elements.txt", "")
                    for p in base.glob("original-*-elements.txt")})
    for name in names:
        if needle and needle not in name:
            continue
        o = base / f"original-{name}-elements.txt"
        r = base / f"rebuilt-{name}-elements.txt"
        if not r.exists():
            print(f"== {name}: no rebuilt dump")
            continue
        ow, rw = parse(o), parse(r)
        # every window's text multiset merged, keyed by window title
        def merged(ws):
            out = Counter()
            frames = {}
            for index, w in enumerate(ws):
                # windows are keyed by their order, not their title: a different
                # navigationTitle shows up as its own AXWindow line below
                title = f"window{index + 1}"
                for k, n in w["texts"].items():
                    out[f"[{title}] {k}"] += n
                    for f in w["frames"].get(k, []):
                        frames.setdefault(f"[{title}] {k}", []).append(f)
            return out, frames
        ok, ofr = merged(ow)
        rkw, rfr = merged(rw)
        only_o = ok - rkw
        only_r = rkw - ok
        moved = []
        if show_frames:
            for k in ok.keys() & rkw.keys():
                if ofr.get(k) and rfr.get(k) and ofr[k] != rfr[k]:
                    moved.append((k, ofr[k][0], rfr[k][0]))
        if not only_o and not only_r and not moved:
            print(f"== {name}: identical ({sum(ok.values())} elements)")
            continue
        print(f"== {name}: original-only {sum(only_o.values())}, rebuilt-only {sum(only_r.values())}")
        for k, n in only_o.items():
            print(f"   - {'x'.join([str(n)]) if n > 1 else ''} {k[:160]}")
        for k, n in only_r.items():
            print(f"   + {'x'.join([str(n)]) if n > 1 else ''} {k[:160]}")
        for k, a, b in moved:
            print(f"   ~ {k[:100]}: {a} -> {b}")


if __name__ == "__main__":
    main()
