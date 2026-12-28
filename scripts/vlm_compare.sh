#!/bin/bash
# VLM compare: original vs rebuilt screenshot for a given stage
# usage: vlm_compare.sh <stage-file-prefix> <focus-prompt> [out-json]
STAGE="$1"; FOCUS="$2"; OUT="${3:-/tmp/vlm-out.json}"
cd /tmp/dl/extract/ui/stages
z-ai vision \
  -p "You are a meticulous UI QA engineer doing pixel-level regression analysis between an ORIGINAL macOS app and its RECONSTRUCTION. IMAGE 1 = original app screenshot. IMAGE 2 = reconstructed app screenshot. Focus: $FOCUS. List EVERY visual difference you can find: layout, colors (give hex estimates), fonts (serif/sans, weights, sizes), spacing, alignment, icons (SF Symbol names), borders, shadows, corner radii, text wording differences, missing or extra elements. Be exhaustive and specific — describe locations by region (top-left, center, sidebar row 2, etc). Number each difference. End with a summary count." \
  -i "original-$STAGE.png" \
  -i "rebuilt-$STAGE.png" \
  -o "$OUT" 2>&1 | tail -2
python3 - "$OUT" <<'EOF'
import json, sys
d = json.load(open(sys.argv[1]))
print(d["choices"][0]["message"]["content"])
EOF
