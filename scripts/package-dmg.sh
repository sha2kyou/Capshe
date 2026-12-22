#!/usr/bin/env bash
# Build the .app, then package it into a draggable DMG and pop the install
# window for quick testing.
#
# Usage: scripts/package-dmg.sh
# Env:   OPEN_DMG_ON_SUCCESS=0   skip the auto-open at the end
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="Capshe"
VOLNAME="Capshe"
APP="$ROOT/build/${APP_NAME}.app"
DIST="$ROOT/dist"

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$ROOT/Capshe/App/Info.plist")
DMG="$DIST/${APP_NAME}-${VERSION}-macos.dmg"

echo "==> building .app (release, arm64)"
bash "$ROOT/scripts/bundle.sh" --release
[[ -d "$APP" ]] || { echo "error: $APP missing after build" >&2; exit 1; }

echo "==> creating $DMG"
bash "$ROOT/scripts/create-dmg.sh" "$APP" "$DMG" "$VOLNAME"

SHA256=$(shasum -a 256 "$DMG" | awk '{print $1}')
printf '%s  %s\n' "$SHA256" "$(basename "$DMG")" > "${DMG}.sha256"

SIZE=$(du -h "$DMG" | awk '{print $1}')
echo ""
echo "SUCCESS: $DMG ($SIZE)"
echo "    sha256: ${DMG}.sha256"
echo "    drag ${APP_NAME}.app into Applications when the window opens."

if [[ "${OPEN_DMG_ON_SUCCESS:-1}" == "1" ]]; then
    echo "==> opening DMG"
    open "$DMG" || true
fi
