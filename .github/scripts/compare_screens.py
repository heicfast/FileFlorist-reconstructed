#!/usr/bin/env python3
"""Compare original vs rebuilt screenshots: sizes, RMS diff, differing-pixel %,
side-by-side composites and diff heatmaps. Writes metrics.json + PNGs."""
import json
import os
import sys

try:
    from PIL import Image, ImageChops, ImageDraw
except ImportError:
    print("PILLOW_MISSING")
    sys.exit(0)

SRC = sys.argv[1] if len(sys.argv) > 1 else "screenshots"
OUT = sys.argv[2] if len(sys.argv) > 2 else "verification"
os.makedirs(OUT, exist_ok=True)

PAIRS = [
    ("original-dmg-window.png", "rebuilt-dmg-window.png", "installer"),
    ("original-app-ui-1.png", "rebuilt-app-ui-1.png", "app-ui-1"),
    ("original-app-ui-2.png", "rebuilt-app-ui-2.png", "app-ui-2"),
]


def rms(a, b):
    """Root-mean-square per-pixel difference (0-255 scale)."""
    diff = ImageChops.difference(a, b).convert("L")
    hist = diff.histogram()
    n = sum(hist)
    sq = sum(i * i * c for i, c in enumerate(hist))
    return (sq / n) ** 0.5 if n else 0.0


def metrics(a_path, b_path):
    a, b = Image.open(a_path).convert("RGB"), Image.open(b_path).convert("RGB")
    size_match = a.size == b.size
    if not size_match:
        b = b.resize(a.size)
    d = ImageChops.difference(a, b).convert("L")
    bbox = d.getbbox()
    hist = d.histogram()
    total = a.size[0] * a.size[1]
    changed = total - hist[0]  # pixels with any difference at all
    # pixels differing by more than 8/255 luminance
    strong = sum(hist[8:])
    return {
        "size_original": list(a.size),
        "size_rebuilt": list(b.size),
        "size_match": size_match,
        "rms_diff": round(rms(a, b), 2),
        "pixels_changed_pct": round(100.0 * changed / total, 2),
        "pixels_strong_diff_pct": round(100.0 * strong / total, 2),
        "diff_bbox": list(bbox) if bbox else None,
    }, a, b


report = {}
for orig_name, rebuilt_name, label in PAIRS:
    o, r = os.path.join(SRC, orig_name), os.path.join(SRC, rebuilt_name)
    if not (os.path.exists(o) and os.path.exists(r)):
        report[label] = {"status": "missing", "files": [orig_name, rebuilt_name]}
        continue
    m, a, b = metrics(o, r)
    m["status"] = "compared"
    report[label] = m
    # side-by-side composite
    w = a.size[0] + b.size[0]
    h = max(a.size[1], b.size[1])
    comp = Image.new("RGB", (w, h), "black")
    comp.paste(a, (0, 0))
    comp.paste(b, (a.size[0], 0))
    comp.save(os.path.join(OUT, f"side-by-side-{label}.png"))
    # diff heatmap (magnified differences)
    d = ImageChops.difference(a, b).convert("L")
    d = d.point(lambda p: min(255, p * 4))  # amplify 4x for visibility
    d.save(os.path.join(OUT, f"diff-{label}.png"))

with open(os.path.join(OUT, "metrics.json"), "w") as f:
    json.dump(report, f, indent=2)
print(json.dumps(report, indent=2))
print("\nNOTE: screenshots of live UIs can never be pixel-identical (clock, "
      "wallpaper, antialiasing). Key parity indicators: diff_bbox should hug "
      "the dynamic regions (menu bar clock, text fields); "
      "pixels_strong_diff_pct should be small when layout/structure match.")
