#!/usr/bin/env bash
# Builds OpenShot-Y.app into ./build for local use.
#   ./build.sh                 release build for this Mac, signed with a local identity
#   CONFIG=debug ./build.sh
#   SIGN_ID="Developer ID Application: Name (TEAMID)" ./build.sh
# For a distributable, notarized DMG use ./release.sh instead.
set -euo pipefail
cd "$(dirname "$0")"

CONFIG="${CONFIG:-release}"
# Default: a self-signed "OpenShot Dev" (or legacy "FrameGrab Dev") code-signing certificate if one
# exists. A stable signature keeps the Screen Recording permission across rebuilds; ad-hoc does not.
if [[ -z "${SIGN_ID:-}" ]]; then
  SIGN_ID="-"
  for c in "OpenShot Dev" "FrameGrab Dev"; do
    if security find-certificate -c "$c" >/dev/null 2>&1; then SIGN_ID="$c"; break; fi
  done
fi

swift build -c "$CONFIG" ${ARCH_FLAGS:-}
BIN_DIR="$(swift build -c "$CONFIG" ${ARCH_FLAGS:-} --show-bin-path)"

APP="build/OpenShot-Y.app"
rm -rf build/OpenShot.app   # pre-rename bundle name
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/OpenShot" "$APP/Contents/MacOS/OpenShot"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$APP/Contents/PkgInfo"

# Login item that handles the global shortcuts when "Stay in menu bar" is off.
HELPER="$APP/Contents/Library/LoginItems/OpenShot-Y Helper.app"
mkdir -p "$HELPER/Contents/MacOS" "$HELPER/Contents/Resources"
cp "$BIN_DIR/OpenShotHelper" "$HELPER/Contents/MacOS/OpenShotHelper"
cp Resources/Helper-Info.plist "$HELPER/Contents/Info.plist"
cp Resources/AppIcon.icns "$HELPER/Contents/Resources/AppIcon.icns"
for k in CFBundleShortVersionString CFBundleVersion; do
  v="$(/usr/libexec/PlistBuddy -c "Print $k" Resources/Info.plist)"
  /usr/libexec/PlistBuddy -c "Set $k $v" "$HELPER/Contents/Info.plist"
done
printf 'APPL????' > "$HELPER/Contents/PkgInfo"
codesign --force --options runtime --timestamp=none --sign "$SIGN_ID" "$HELPER"

codesign --force --options runtime --timestamp=none --entitlements Resources/OpenShot.entitlements \
  --sign "$SIGN_ID" "$APP"
echo "Built $APP (signed with: $SIGN_ID)"
