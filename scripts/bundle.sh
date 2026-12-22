#!/usr/bin/env bash
# Export the signed Xcode product for local installation or distribution.
set -euo pipefail
cd "$(dirname "$0")/.."

[[ $# -le 1 ]] || { echo "Usage: $0 [--debug|--release]" >&2; exit 2; }
case "${1:-${CONFIG:-debug}}" in
    --debug|debug|Debug) configuration=Debug ;;
    --release|release|Release) configuration=Release ;;
    *) echo "Usage: $0 [--debug|--release]" >&2; exit 2 ;;
esac

settings=()
if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    settings+=("CODE_SIGN_IDENTITY=$SIGN_IDENTITY")
elif security find-identity -p codesigning | grep -qF '"Capshe Self-Signed"'; then
    settings+=("CODE_SIGN_IDENTITY=Capshe Self-Signed")
fi

if [[ -n "${SPARKLE_PUBLIC_ED_KEY:-}" ]]; then
    [[ "$SPARKLE_PUBLIC_ED_KEY" =~ ^[A-Za-z0-9+/]{43}=$ ]] || { echo "Invalid Sparkle public key" >&2; exit 1; }
    settings+=("SPARKLE_PUBLIC_ED_KEY=$SPARKLE_PUBLIC_ED_KEY")
fi
if [[ "${GITHUB_EVENT_NAME:-}" == push && "${GITHUB_REF_TYPE:-}" == tag ]]; then
    : "${SPARKLE_PUBLIC_ED_KEY:?Missing Sparkle public key for tagged release}"
    : "${CAPSHE_VERSION:?Missing release version}"
    settings+=("MARKETING_VERSION=$CAPSHE_VERSION")
fi

commit="${CAPSHE_BUILD_COMMIT:-$(git rev-parse --short=7 HEAD)}"
[[ "$commit" =~ ^[0-9a-fA-F]{7,}$ ]] || { echo "Invalid Git commit" >&2; exit 1; }
settings+=("CAPSHE_BUILD_COMMIT=$commit")
derived="$PWD/build/DerivedData"
xcodebuild -quiet -project "Capshe.xcodeproj" -scheme Capshe -configuration "$configuration" \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath "$derived" \
    -onlyUsePackageVersionsFromResolvedFile "${settings[@]}" build

# Xcode embeds the prebuilt universal Sparkle helpers. Export their signed arm64 slices.
stage="$(mktemp -d "$PWD/build/export.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
app="$stage/Capshe.app"
ditto --arch arm64 "$derived/Build/Products/$configuration/Capshe.app" "$app"
contents="$app/Contents"
extension="$contents/PlugIns/CapsheShareExtension.appex/Contents"
sparkle="$contents/Frameworks/Sparkle.framework/Versions/Current"
version="$(plutil -extract CFBundleShortVersionString raw -o - "$contents/Info.plist")"
for plist in "$contents/Info.plist" "$extension/Info.plist"; do
    for key in CFBundleShortVersionString CFBundleVersion; do
        [[ "$(plutil -extract "$key" raw -o - "$plist")" == "$version" ]] || {
            echo "Expected $key=$version in $plist" >&2; exit 1
        }
    done
done
for binary in "$contents/MacOS/Capshe" "$extension/MacOS/CapsheShareExtension" \
    "$sparkle/Sparkle" "$sparkle/Autoupdate" "$sparkle/Updater.app/Contents/MacOS/Updater" \
    "$sparkle"/XPCServices/*.xpc/Contents/MacOS/*; do
    [[ "$(lipo -archs "$binary")" == arm64 ]] || { echo "Expected arm64: $binary" >&2; exit 1; }
done
for source in Resources/*.lproj/Localizable.strings; do
    [[ -s "$contents/$source" ]] || { echo "Missing resource: $source" >&2; exit 1; }
done
for file in AppIcon.icns Assets.car LICENSE Sparkle-LICENSE.txt; do
    [[ -s "$contents/Resources/$file" ]] || { echo "Missing resource: $file" >&2; exit 1; }
done
[[ -s "$extension/Resources/AppIcon.icns" ]] || { echo "Missing share extension icon" >&2; exit 1; }
codesign --verify --deep --strict "$app"
if [[ -e build/Capshe.app ]]; then mv "build/Capshe.app" "$stage/previous.app"; fi
mv "$app" "build/Capshe.app"
echo "Built build/Capshe.app ($configuration, arm64)"
