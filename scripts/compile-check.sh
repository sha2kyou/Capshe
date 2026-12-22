#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
exec xcodebuild -quiet -project "Capshe.xcodeproj" -scheme Capshe -configuration Debug \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath "build/DerivedData" \
    -onlyUsePackageVersionsFromResolvedFile build
