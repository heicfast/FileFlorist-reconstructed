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

# Sparkle resolution: the original binary links @rpath/Sparkle.framework/…
# and relies on dyld's app-bundle frameworks fallback (it has no LC_RPATH).
# Our SwiftPM-built binary gets the rpath explicitly so it resolves Sparkle
# under every launch mode (open, direct exec, Finder).
if command -v install_name_tool >/dev/null; then
    install_name_tool -add_rpath @executable_path/../Frameworks "$CONT/MacOS/File Florist" 2>/dev/null || true
    echo "rpath: @executable_path/../Frameworks added to File Florist"
fi

# --- app extensions ---
for ex in FloristWidgets FloristBadges; do
    mkdir -p "$CONT/PlugIns/$ex.appex/Contents/MacOS"
    cp "$BUILD/$ex" "$CONT/PlugIns/$ex.appex/Contents/MacOS/$ex"
    cp "$REPO/Bundled/PlugIns/$ex.appex/Contents/Info.plist" "$CONT/PlugIns/$ex.appex/Contents/"
done

# --- Sparkle (vendored, byte-identical to the original's copy) ---
mkdir -p "$CONT/Frameworks"
cp -R "$REPO/Bundled/Sparkle.xcframework/macos-arm64/Sparkle.framework" "$CONT/Frameworks/Sparkle.framework"

# Restore the ORIGINAL canonical framework layout (the vendored copy is flat
# because the sandbox forbids symlinks; the runner is real macOS and can make
# them). Original evidence: Sparkle->Versions/Current/Sparkle, Headers, Modules,
# PrivateHeaders, Resources, Autoupdate, Updater.app + Versions/Current->B.
FRAMEWORK="$CONT/Frameworks/Sparkle.framework"
if [ ! -d "$FRAMEWORK/Versions" ]; then
    mkdir -p "$FRAMEWORK/Versions/B"
    for item in Sparkle Headers Modules PrivateHeaders Resources Autoupdate Updater.app; do
        [ -e "$FRAMEWORK/$item" ] && mv "$FRAMEWORK/$item" "$FRAMEWORK/Versions/B/$item"
    done
    ln -s B "$FRAMEWORK/Versions/Current"
    for item in Sparkle Headers Modules PrivateHeaders Resources Autoupdate Updater.app; do
        ln -s "Versions/Current/$item" "$FRAMEWORK/$item"
    done
    echo "Sparkle: canonical Versions/B layout restored"
fi

# --- resources (byte-identical to the original's) ---
cp "$REPO/Resources/Info.plist" "$CONT/Info.plist"
for item in AppIcon.icns Assets.car Confidence.mlmodelc ConfidenceRules.mlmodelc \
            PaperKinds.mlmodelc PaperWorld.mlmodelc Metadata.appintents \
            de.lproj en.lproj es.lproj hi.lproj ja.lproj; do
    cp -R "$REPO/Resources/$item" "$CONT/Resources/"
done
# The outer signature manifest the original ships at Contents/CodeResources
# (a 1.8KB file — the pre-signature stub, distinct from
# Contents/_CodeSignature/CodeResources the ad-hoc re-sign writes).
cp "$REPO/Resources/CodeResources" "$CONT/CodeResources"

# --- Sparkle's ar/da localizations (byte-parity, run-audit fix) ---
# The original DMG's Sparkle carries ar.lproj + da.lproj Sparkle.strings that
# the Linux pytsk3 extraction cannot read (damaged catalog records — hfs_
# dir_open_meta nodesize errors on exactly these two dirs). On macOS, mount
# the original DMG and copy the two lprojs across; skip elsewhere.
if command -v hdiutil >/dev/null 2>&1 && [ -f "$REPO/upload/FileFlorist-1.0.0.dmg" ]; then
    mkdir -p /tmp/ffparitymnt
    if hdiutil attach "$REPO/upload/FileFlorist-1.0.0.dmg" -noverify -readonly -nobrowse \
        -mountpoint /tmp/ffparitymnt >/dev/null 2>&1; then
        ORIG_SPARKLE="/tmp/ffparitymnt/File Florist.app/Contents/Frameworks/Sparkle.framework/Versions/B/Resources"
        for lproj in ar.lproj da.lproj; do
            if [ -d "$ORIG_SPARKLE/$lproj" ]; then
                cp -R "$ORIG_SPARKLE/$lproj" "$FRAMEWORK/Versions/B/Resources/"
                echo "Sparkle: $lproj copied from the original (byte-parity)"
            fi
        done
        hdiutil detach /tmp/ffparitymnt -force -quiet >/dev/null 2>&1 || true
    fi
fi

echo "Assembled: $APP"
du -sh "$APP"

# --- codesign (ad-hoc; the real release signature belongs to the vendor) ---
# Sign ONLY our own code: the appex bundles + the outer app WITHOUT --deep,
# so Sparkle's original vendor signature (inside the vendored framework)
# stays byte-identical. A --deep re-sign would rewrite Sparkle/Updater/Autoupdate.
if command -v codesign >/dev/null; then
    codesign --force --sign - "$CONT/PlugIns/FloristWidgets.appex" >/dev/null 2>&1 || true
    codesign --force --sign - "$CONT/PlugIns/FloristBadges.appex" >/dev/null 2>&1 || true
    codesign --force --sign - "$APP" >/dev/null 2>&1 || true
    echo "codesign: ad-hoc (appexes + app; Sparkle vendor signature preserved)"
fi
echo "Next: create the DMG with scripts/bundle_dmg.sh"
