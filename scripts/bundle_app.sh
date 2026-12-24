#!/bin/bash
# Assemble "File Florist.app" from SwiftPM build products + vendored/original
# resources — the same layout the original DMG ships.
# Run on macOS after `swift build -c release` (or pass BUILD_DIR).
# Usage: ./scripts/bundle_app.sh [build-dir] [out-dir]
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
BUILD=${1:-$REPO/.build/release}
OUT=${2:-$REPO/dist}
APP="$OUT/File Florist.app"
CONT="$APP/Contents"

rm -rf "$APP"
mkdir -p "$CONT/MacOS" "$CONT/PlugIns" "$CONT/Resources" "$OUT"

# --- main executable + helper ---
cp "$BUILD/Tidy" "$CONT/MacOS/File Florist"
cp "$BUILD/FloristReader" "$CONT/MacOS/FloristReader"

# --- app extensions ---
for ex in FloristWidgets FloristBadges; do
    mkdir -p "$CONT/PlugIns/$ex.appex/Contents/MacOS"
    cp "$BUILD/$ex" "$CONT/PlugIns/$ex.appex/Contents/MacOS/$ex"
    cp "$REPO/Bundled/PlugIns/$ex.appex/Contents/Info.plist" "$CONT/PlugIns/$ex.appex/Contents/"
done

# --- Sparkle (vendored, byte-identical to the original's copy) ---
mkdir -p "$CONT/Frameworks"
cp -R "$REPO/Bundled/Sparkle.xcframework/macos-arm64/Sparkle.framework" "$CONT/Frameworks/Sparkle.framework"

# --- resources (byte-identical to the original's) ---
cp "$REPO/Resources/Info.plist" "$CONT/Info.plist"
for item in AppIcon.icns Assets.car Confidence.mlmodelc ConfidenceRules.mlmodelc \
            PaperKinds.mlmodelc PaperWorld.mlmodelc Metadata.appintents \
            de.lproj en.lproj es.lproj hi.lproj ja.lproj; do
    cp -R "$REPO/Resources/$item" "$CONT/Resources/"
done

echo "Assembled: $APP"
du -sh "$APP"

# --- codesign (ad-hoc; the real release signature belongs to the vendor) ---
if command -v codesign >/dev/null; then
    codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true
    echo "codesign: ad-hoc"
fi
echo "Next: create the DMG with scripts/bundle_dmg.sh"
