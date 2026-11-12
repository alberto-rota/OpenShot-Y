#!/usr/bin/env bash
# Builds a universal (Apple silicon + Intel) OpenShot.app, signs it, packs a DMG and, when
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

APP="build/OpenShot.app"
if [[ -n "${SIGN_ID:-}" && "$SIGN_ID" == Developer\ ID* ]]; then
  # Re-sign with a secure timestamp, required for notarization.
  codesign --force --options runtime --timestamp --entitlements Resources/OpenShot.entitlements --sign "$SIGN_ID" "$APP"
fi
codesign --verify --strict --verbose=2 "$APP"
lipo -info "$APP/Contents/MacOS/OpenShot"

mkdir -p dist
DMG="dist/OpenShot-$VERSION.dmg"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
rm -f "$DMG"
hdiutil create -volname "OpenShot $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO -imagekey zlib-level=9 "$DMG" >/dev/null
if [[ -n "${SIGN_ID:-}" ]]; then codesign --force --sign "$SIGN_ID" "$DMG"; fi

if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$DMG"
  xcrun stapler validate "$DMG"
else
  echo "note: NOTARY_PROFILE not set, skipping notarization"
fi

mkdir -p site/downloads
cp "$DMG" site/downloads/
(cd dist && shasum -a 256 "OpenShot-$VERSION.dmg") | tee "site/downloads/OpenShot-$VERSION.dmg.sha256"
echo "Release ready: $DMG"
