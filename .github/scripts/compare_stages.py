#!/usr/bin/env python3
"""Stage-aware screenshot comparison: pairs stages/original-*.png with
stages/rebuilt-*.png by stage suffix, computes per-stage metrics (size, RMS,
diff-pixel %, mean abs diff), writes side-by-side composites and a summary
metrics.json. Also compares licence-sim stages if present."""
import glob
import json
import os
import sys

try:
    from PIL import Image, ImageChops, ImageDraw
except ImportError:
    print("PILLOW_MISSING")
    sys.exit(0)

SRC = sys.argv[1] if len(sys.argv) > 1 else "screenshots/stages"
OUT = sys.argv[2] if len(sys.argv) > 2 else "verification"
os.makedirs(OUT, exist_ok=True)


def rms(a, b):
    diff = ImageChops.difference(a, b).convert("L")
    hist = diff.histogram()
    n = sum(hist)
    sq = sum(i * i * c for i, c in enumerate(hist))
    return (sq / n) ** 0.5 if n else 0.0


def pair_metrics(stage, a_path, b_path):
    a, b = Image.open(a_path).convert("RGB"), Image.open(b_path).convert("RGB")
    if a.size != b.size:
        b = b.resize(a.size)
    d = ImageChops.difference(a, b).convert("L")
    hist = d.histogram()
    n = sum(hist) or 1
    changed = sum(hist[16:]) / n * 100.0        # pixels differing by >15/255
    mean = sum(i * c for i, c in enumerate(hist)) / n
    # side-by-side composite
    w = a.size[0] + b.size[0] + 8
    h = max(a.size[1], b.size[1]) + 24
    canvas = Image.new("RGB", (w, h), "white")
    canvas.paste(a, (0, 24))
    canvas.paste(b, (a.size[0] + 8, 24))
    draw = ImageDraw.Draw(canvas)
    draw.text((2, 4), f"ORIGINAL  {stage}", fill="black")
    draw.text((a.size[0] + 10, 4), f"REBUILT  {stage}", fill="black")
    comp_path = os.path.join(OUT, f"side-by-side-{stage}.png")
    canvas.save(comp_path)
    return {
        "stage": stage,
        "rms": round(rms(a, b), 2),
        "changed_pct": round(changed, 2),
        "mean_abs": round(mean, 2),
        "size": list(a.size),
        "composite": comp_path,
    }


def main():
    stages = set()
    for p in glob.glob(os.path.join(SRC, "original-*.png")):
        name = os.path.basename(p)[len("original-"):]
        stages.add(name)
    results = []
    for stage in sorted(stages):
        a = os.path.join(SRC, f"original-{stage}")
        b = os.path.join(SRC, f"rebuilt-{stage}")
        if os.path.exists(a) and os.path.exists(b):
            try:
                results.append(pair_metrics(stage, a, b))
            except Exception as e:
                results.append({"stage": stage, "error": str(e)})
        else:
            results.append({"stage": stage, "missing": True})
    with open(os.path.join(OUT, "stage-metrics.json"), "w") as f:
        json.dump(results, f, indent=2)
    print(f"{len(results)} stages compared")
    for r in results:
        if "error" in r:
            print(f"  {r['stage']}: ERROR {r['error']}")
        elif "missing" in r:
            print(f"  {r['stage']}: MISSING one side")
        else:
            print(f"  {r['stage']}: rms={r['rms']} changed={r['changed_pct']}% mean={r['mean_abs']}")


if __name__ == "__main__":
    main()
