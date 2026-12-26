#!/usr/bin/env python3
"""Analyze stage screenshots: blank detection + original-vs-rebuilt stats."""
import sys
from pathlib import Path
from PIL import Image
import numpy as np

def stats(p):
    im = Image.open(p).convert("L")
    a = np.asarray(im, dtype=np.float32)
    return {
        "size": im.size,
        "mean": a.mean(),
        "std": a.std(),
        "nonwhite": (a < 245).mean(),
        "dark": (a < 128).mean(),
    }

base = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(
    "/home/z/my-project/tool-results/artifacts-51771444081/screenshots/stages")
names = sorted({p.name.split("-", 1)[1] for p in base.glob("original-*.png")})
print(f"{'stage':24} {'orig mean/std/dark%':>26} {'rebuilt mean/std/dark%':>26} verdict")
for n in names:
    o, r = base / f"original-{n}", base / f"rebuilt-{n}"
    if not o.exists() or not r.exists():
        continue
    so, sr = stats(o), stats(r)
    blank_r = so["dark"] < 0.001 and sr["dark"] < 0.001
    verdict = "BOTH-BLANK" if blank_r else ("rebuilt-blank?" if sr["dark"] < 0.002 else "ok")
    print(f"{n:24} {so['mean']:7.1f}/{so['std']:6.1f}/{so['dark']*100:5.1f}%"
          f" {sr['mean']:7.1f}/{sr['std']:6.1f}/{sr['dark']*100:5.1f}%  {verdict}")
