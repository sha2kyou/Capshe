#!/usr/bin/env bash
# Create a draggable macOS DMG from an existing .app bundle.
set -euo pipefail

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
    echo "usage: $0 <path-to-app> <output-dmg> [volume-name]" >&2
    exit 64
fi

APP_PATH="$1"
OUTPUT_DMG="$2"
VOLNAME="${3:-Capshe}"

if [ ! -d "$APP_PATH" ]; then
    echo "error: app bundle not found: $APP_PATH" >&2
    exit 1
fi

APP_BUNDLE="$(basename "$APP_PATH")"
if [[ "$APP_BUNDLE" != *.app ]]; then
    echo "error: expected a .app bundle, got: $APP_PATH" >&2
    exit 1
fi

OUTPUT_DIR="$(dirname "$OUTPUT_DMG")"
mkdir -p "$OUTPUT_DIR"
STAGE="$(mktemp -d "$OUTPUT_DIR/.capshe-dmg.XXXXXX")"
cleanup() {
    rm -rf "$STAGE"
}
trap cleanup EXIT

mkdir "$STAGE/root"
ditto "$APP_PATH" "$STAGE/root/$APP_BUNDLE"
ln -s /Applications "$STAGE/root/Applications"

if diskutil image create from --help >/dev/null 2>&1; then
    diskutil image create from --volumeName "$VOLNAME" --format UDZO \
        "$STAGE/root" "$STAGE/image.dmg" >/dev/null
else
    hdiutil create -volname "$VOLNAME" -srcfolder "$STAGE/root" \
        -format UDZO -fs HFS+ "$STAGE/image.dmg" >/dev/null
fi
mv -f "$STAGE/image.dmg" "$OUTPUT_DMG"
