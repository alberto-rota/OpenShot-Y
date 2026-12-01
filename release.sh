#!/usr/bin/env bash
# Builds a universal (Apple silicon + Intel) OpenShot-Y.app, signs it, packs a DMG and, when
# configured, notarizes and staples it.
#
#   SIGN_ID="Developer ID Application: Your Name (TEAMID)" \
#   NOTARY_PROFILE="openshot-notary" ./release.sh
#
# One-time notary setup (stores an app-specific password in your keychain):
#   xcrun notarytool store-credentials openshot-notary --apple-id you@example.com --team-id TEAMID
#
# Without SIGN_ID the local identity from build.sh is used: fine for testing, but other Macs will
# refuse to open the app (Gatekeeper requires a Developer ID signature and notarization).
set -euo pipefail
cd "$(dirname "$0")"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist)"
ARCH_FLAGS="--arch arm64 --arch x86_64" ./build.sh

APP="build/OpenShot-Y.app"
if [[ -n "${SIGN_ID:-}" && "$SIGN_ID" == Developer\ ID* ]]; then
  # Re-sign with a secure timestamp, required for notarization (inside out: helper first).
  codesign --force --options runtime --timestamp --sign "$SIGN_ID" "$APP/Contents/Library/LoginItems/OpenShot-Y Helper.app"
  codesign --force --options runtime --timestamp --entitlements Resources/OpenShot.entitlements --sign "$SIGN_ID" "$APP"
fi
codesign --verify --strict --verbose=2 "$APP"
lipo -info "$APP/Contents/MacOS/OpenShot"
lipo -info "$APP/Contents/Library/LoginItems/OpenShot-Y Helper.app/Contents/MacOS/OpenShotHelper"

mkdir -p dist
DMG="dist/OpenShot-Y-$VERSION.dmg"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

# Background art (1x + 2x merged into one HiDPI TIFF), hidden in .background.
mkdir -p "$STAGE/.background"
swift scripts/dmg-background.swift "$STAGE/.background/bg1.png" 1
swift scripts/dmg-background.swift "$STAGE/.background/bg2.png" 2
tiffutil -cathidpicheck "$STAGE/.background/bg1.png" "$STAGE/.background/bg2.png" -out "$STAGE/.background/background.tiff" >/dev/null
rm "$STAGE/.background/"bg?.png

# Writable image first, so Finder can store the window layout in its .DS_Store.
VOLNAME="OpenShot-Y $VERSION"
RW="$STAGE.rw.dmg"
trap 'rm -rf "$STAGE" "$RW"' EXIT
rm -f "$DMG"
hdiutil detach "/Volumes/$VOLNAME" -force >/dev/null 2>&1 || true
hdiutil create -volname "$VOLNAME" -srcfolder "$STAGE" -fs HFS+ -format UDRW -size 200m "$RW" >/dev/null
DEVICE="$(hdiutil attach -readwrite -noverify -noautoopen "$RW" | awk '/Apple_HFS/ {print $1}')"

# Window 800×685 (plus the title bar) with 128 pt icons; positions match scripts/dmg-background.swift.
# Needs Automation permission for Finder the first time (System Settings › Privacy & Security).
osascript <<EOF
tell application "Finder"
  tell disk "$VOLNAME"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set bounds of container window to {200, 100, 1000, 813}
    set opts to the icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 128
    set text size of opts to 13
    set background picture of opts to file ".background:background.tiff"
    set position of item "OpenShot-Y.app" of container window to {250, 150}
    set position of item "Applications" of container window to {550, 150}
    update without registering applications
    delay 1
    close
    -- Finder often ignores the first bounds; reopen and set them again so they stick.
    open
    delay 1
    set bounds of container window to {200, 100, 1000, 813}
    delay 2
    close
  end tell
end tell
EOF
sync
hdiutil detach "$DEVICE" >/dev/null
hdiutil convert "$RW" -format UDZO -imagekey zlib-level=9 -o "$DMG" >/dev/null
if [[ -n "${SIGN_ID:-}" ]]; then codesign --force --sign "$SIGN_ID" "$DMG"; fi

if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$DMG"
  xcrun stapler validate "$DMG"
else
  echo "note: NOTARY_PROFILE not set, skipping notarization"
fi

(cd dist && shasum -a 256 "OpenShot-Y-$VERSION.dmg") | tee "$DMG.sha256"

# The DMG is served from GitHub Releases, which counts downloads (see `gh release view`).
# Set PUBLISH=1 to create the release; it tags the pushed HEAD of main as v$VERSION.
REPO="alberto-rota/OpenShot-Y"
URL="https://github.com/$REPO/releases/download/v$VERSION/OpenShot-Y-$VERSION.dmg"
if [[ "${PUBLISH:-}" == 1 ]]; then
  gh release create "v$VERSION" -R "$REPO" --target "$(git rev-parse origin/main)" \
    --title "OpenShot Y $VERSION" --notes "Universal build for Apple silicon and Intel, macOS 15 or later." \
    "$DMG" "$DMG.sha256"
  echo "Published: $URL"
else
  echo "Release ready: $DMG (run again with PUBLISH=1 to upload it to GitHub Releases)"
fi
echo "Point the site at it: update the download links in site/*.html, site/demo.js and site/vercel.json to $URL"
