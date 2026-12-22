#!/bin/bash
# Render the three example images from inspected, current Capshe/Safari captures.
set -euo pipefail
if [ "$#" -ne 3 ]; then
  echo "Usage: $0 SOURCE.png EDITOR.png OUTPUT_DIR" >&2
  exit 64
fi
CAPSHE="${CAPSHE:-/Applications/Capshe.app/Contents/MacOS/Capshe}"
DEMO_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_DIR="$3"
mkdir -p "$OUTPUT_DIR"
render() {
  "$CAPSHE" agent validate --input "$1" --spec "$DEMO_DIR/$2.json"
  "$CAPSHE" agent annotate --input "$1" --spec "$DEMO_DIR/$2.json" --out "$OUTPUT_DIR/$3.png"
}
render "$1" spotlight spotlight
render "$1" magnifier magnifier
render "$2" editor-frame editor
