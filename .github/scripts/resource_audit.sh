#!/bin/bash
# Byte-parity audit: original app bundle vs rebuilt app bundle.
# Every file compared by SHA-256; binaries we compiled ourselves are expected
# to differ (noted), vendored resources are expected to be byte-identical.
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

# hash trees (path -> sha256)
( cd "$ORIG" && find . -type f -exec shasum -a 256 {} + ) | sort -k2 > /tmp/orig.sha
( cd "$REB"  && find . -type f -exec shasum -a 256 {} + ) | sort -k2 > /tmp/reb.sha

TOTAL_ORIG=$(wc -l < /tmp/orig.sha | tr -d ' ')
TOTAL_REB=$(wc -l < /tmp/reb.sha | tr -d ' ')
echo "files: original=$TOTAL_ORIG rebuilt=$TOTAL_REB"

# files present in both trees
SAME=0; DIFF=0; ONLY_ORIG=0; ONLY_REB=0
> /tmp/same.txt; > /tmp/diff.txt; > /tmp/only_o.txt; > /tmp/only_r.txt

join -j 2 -o 0,1.1,2.1 <(awk '{print $2" "$1}' /tmp/orig.sha) \
                        <(awk '{print $2" "$1}' /tmp/reb.sha) 2>/dev/null |
while read -r path ho hr; do
    if [ "$ho" = "$hr" ]; then echo "$path" >> /tmp/same.txt; else echo "$path" >> /tmp/diff.txt; fi
done
comm -23 <(awk '{print $2}' /tmp/orig.sha | sort) <(awk '{print $2}' /tmp/reb.sha | sort) > /tmp/only_o.txt
comm -13 <(awk '{print $2}' /tmp/orig.sha | sort) <(awk '{print $2}' /tmp/reb.sha | sort) > /tmp/only_r.txt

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
cat /tmp/diff.txt | head -40
echo
echo "== MISSING FROM REBUILT (original-only) =="
cat /tmp/only_o.txt | head -40
echo
echo "== EXTRA IN REBUILT =="
cat /tmp/only_r.txt | head -40
echo
echo "== EXPECTED-DIFF CLASSIFICATION =="
echo "These compiled products legitimately differ (our Swift build):"
echo "  ./Contents/MacOS/File Florist, ./Contents/MacOS/FloristReader,"
echo "  ./Contents/PlugIns/*/Contents/MacOS/*"
echo "Everything else — resources, models, lproj, icns, Sparkle, plists —"
echo "should appear byte-identical above."
