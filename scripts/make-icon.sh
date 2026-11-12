#!/usr/bin/env bash
# Regenerates Resources/AppIcon.icns from Resources/Icon/AppIcon.svg.
set -euo pipefail
cd "$(dirname "$0")/.."
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
swiftc -O scripts/render-svg.swift -o "$TMP/render"
SET="$TMP/AppIcon.iconset"
mkdir -p "$SET"
for s in 16 32 128 256 512; do
  "$TMP/render" Resources/Icon/AppIcon.svg "$SET/icon_${s}x${s}.png" "$s"
  "$TMP/render" Resources/Icon/AppIcon.svg "$SET/icon_${s}x${s}@2x.png" "$((s * 2))"
done
iconutil -c icns "$SET" -o Resources/AppIcon.icns
"$TMP/render" Resources/Icon/AppIcon.svg Resources/Icon/AppIcon-1024.png 1024
echo "Wrote Resources/AppIcon.icns"
