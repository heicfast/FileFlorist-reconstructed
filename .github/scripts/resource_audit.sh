#!/bin/bash
# Byte-parity audit: original app bundle vs rebuilt app bundle.
# Every file compared by SHA-256; binaries we compiled ourselves are expected
# to differ (noted), vendored resources are expected to be byte-identical.
# Space-safe: shasum output is split on its two-space hash/path separator and
# re-encoded as path<TAB>hash.
# Usage: resource_audit.sh <original.app> <rebuilt.app>
set -uo pipefail
ORIG=${1:?original app path}
REB=${2:?rebuilt app path}

echo "== Resource byte-parity audit =="
echo "original: $ORIG"
echo "rebuilt : $REB"
echo

if [ ! -d "$ORIG" ]; then echo "FATAL: original app missing; cannot audit"; exit 0; fi
if [ ! -d "$REB" ]; then echo "FATAL: rebuilt app missing; cannot audit"; exit 0; fi

# hash trees -> path<TAB>sha256, sorted by path
( cd "$ORIG" && find . -type f -exec shasum -a 256 {} + ) | awk -F'  ' '{print $2"\t"$1}' | sort > /tmp/orig.tsv
( cd "$REB"  && find . -type f -exec shasum -a 256 {} + ) | awk -F'  ' '{print $2"\t"$1}' | sort > /tmp/reb.tsv

TOTAL_ORIG=$(wc -l < /tmp/orig.tsv | tr -d ' ')
TOTAL_REB=$(wc -l < /tmp/reb.tsv | tr -d ' ')
echo "files: original=$TOTAL_ORIG rebuilt=$TOTAL_REB"

> /tmp/same.txt; > /tmp/diff.txt
cut -f1 /tmp/orig.tsv > /tmp/orig.paths
cut -f1 /tmp/reb.tsv  > /tmp/reb.paths

# files in both trees: compare hashes
join -t "$(printf '\t')" -1 1 -2 1 -o 0,1.2,2.2 /tmp/orig.tsv /tmp/reb.tsv 2>/dev/null |
while IFS="$(printf '\t')" read -r path ho hr; do
    if [ "$ho" = "$hr" ]; then echo "$path" >> /tmp/same.txt; else echo "$path" >> /tmp/diff.txt; fi
done
comm -23 /tmp/orig.paths /tmp/reb.paths > /tmp/only_o.txt
comm -13 /tmp/orig.paths /tmp/reb.paths > /tmp/only_r.txt

SAME=$(wc -l < /tmp/same.txt | tr -d ' ')
DIFF=$(wc -l < /tmp/diff.txt | tr -d ' ')
ONLY_ORIG=$(wc -l < /tmp/only_o.txt | tr -d ' ')
ONLY_REB=$(wc -l < /tmp/only_r.txt | tr -d ' ')

echo
echo "== SUMMARY =="
echo "byte-identical        : $SAME / $TOTAL_ORIG ($(( TOTAL_ORIG ? 100*SAME/TOTAL_ORIG : 0 ))%)"
echo "differ (binaries ok)  : $DIFF"
echo "only in original      : $ONLY_ORIG"
echo "only in rebuilt       : $ONLY_REB"
echo
echo "== DIFFERING FILES =="
head -40 /tmp/diff.txt
echo
echo "== MISSING FROM REBUILT (original-only) =="
head -40 /tmp/only_o.txt
echo
echo "== EXTRA IN REBUILT =="
head -40 /tmp/only_r.txt
echo
echo "== EXPECTED-DIFF CLASSIFICATION =="
echo "These compiled products legitimately differ (our Swift build):"
echo "  ./Contents/MacOS/File Florist, ./Contents/MacOS/FloristReader,"
echo "  ./Contents/PlugIns/*/Contents/MacOS/*"
echo "Everything else — resources, models, lproj, icns, Sparkle, plists —"
echo "should appear byte-identical above."

# ---- layout-normalized pass (framework Version flattening) ----
# The vendored Sparkle.framework may be flat while the original uses
# Versions/B/... — same bytes, different paths. This pass says so.
norm() {  # normalize "…/Versions/B/rest" -> "…/rest" ; "…/Versions/Current" -> drop
    sed -E 's#/Versions/[A-Z]/#/#; /\/Versions\/Current$/d; /\/Versions\/Current/d' "$1"
}
norm /tmp/orig.tsv | grep -v '_CodeSignature/CodeResources' | grep -v '^\./Contents/CodeResources' | sort > /tmp/orign.tsv
norm /tmp/reb.tsv  | grep -v '_CodeSignature/CodeResources' | grep -v '^\./Contents/CodeResources' | sort > /tmp/rebn.tsv
cut -f1 /tmp/orign.tsv > /tmp/orign.paths; cut -f1 /tmp/rebn.tsv > /tmp/rebn.paths
> /tmp/nsame.txt; > /tmp/ndiff.txt
join -t "$(printf '\t')" -1 1 -2 1 -o 0,1.2,2.2 /tmp/orign.tsv /tmp/rebn.tsv 2>/dev/null |
while IFS="$(printf '\t')" read -r path ho hr; do
    if [ "$ho" = "$hr" ]; then echo "$path" >> /tmp/nsame.txt; else echo "$path" >> /tmp/ndiff.txt; fi
done
NSAME=$(wc -l < /tmp/nsame.txt | tr -d ' ')
NDIFF=$(wc -l < /tmp/ndiff.txt | tr -d ' ')
NORIG=$(wc -l < /tmp/orign.paths | tr -d ' ')
echo
echo "== LAYOUT-NORMALIZED (framework Versions flattened, signatures excluded) =="
echo "byte-identical        : $NSAME / $NORIG ($(( NORIG ? 100*NSAME/NORIG : 0 ))%)"
echo "differ                : $NDIFF"
head -12 /tmp/ndiff.txt
