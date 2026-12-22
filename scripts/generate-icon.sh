#!/usr/bin/env bash
# Usage: scripts/generate-icon.sh [path/to/source.svg]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
exec xcrun swift -module-cache-path "$ROOT/build/IconModuleCache" "$ROOT/scripts/generate-icon.swift" \
    "${1:-$ROOT/design/appIcon.svg}" "$ROOT/Resources"
