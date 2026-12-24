#!/bin/bash
# Create FileFlorist-1.0.0.dmg from the assembled app + the original volume
# furniture (.background, .VolumeIcon.icns, .DS_Store) + Applications symlink.
# Run on macOS with "File Florist.app" in the staging dir.
# Usage: ./scripts/bundle_dmg.sh [app-dir] [out-dmg]
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
APPDIR=${1:-$REPO/dist}
OUT=${2:-$REPO/dist/FileFlorist-1.0.0.dmg}
# tolerate being passed an output directory instead of a file path
if [ -d "$OUT" ]; then OUT="$OUT/FileFlorist-1.0.0.dmg"; fi
VOL="File Florist"
STAGE=$(mktemp -d)

mkdir -p "$STAGE/$VOL"
cp -R "$APPDIR/File Florist.app" "$STAGE/$VOL/"
cp -R "$REPO/DmgFurniture/.background" "$STAGE/$VOL/.background"
cp "$REPO/DmgFurniture/.DS_Store" "$STAGE/$VOL/.DS_Store"
cp "$REPO/DmgFurniture/.VolumeIcon.icns" "$STAGE/$VOL/.VolumeIcon.icns"
ln -s /Applications "$STAGE/$VOL/Applications"

rm -f "$OUT"
hdiutil create -volname "$VOL" -srcfolder "$STAGE/$VOL" -ov -format UDZO "$OUT"
echo "Created: $OUT"
hdiutil imageinfo "$OUT" | head -20
rm -rf "$STAGE"
