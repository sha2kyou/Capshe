#!/usr/bin/env bash
# Generate and verify the release attachment on the Mac that built the ZIP.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${SPARKLE_PRIVATE_KEY:?Missing Sparkle signing key}"
export -n SPARKLE_PRIVATE_KEY
: "${SPARKLE_PUBLIC_ED_KEY:?Missing Sparkle public key}"
: "${GITHUB_REF_NAME:?Missing release tag}"
: "${GITHUB_RUN_NUMBER:?Missing release build number}"
: "${VERSION:?Missing release version}"
tools="$PWD/.build/artifacts/sparkle/Sparkle/bin"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
archive="Capshe-$VERSION-macos.zip"
feed="$work/appcast.xml"
repo="https://github.com/sha2kyou/Capshe"
prefix="$repo/releases/download/$GITHUB_REF_NAME/"
info=build/Capshe.app/Contents/Info.plist
[[ "$(/usr/libexec/PlistBuddy -c 'Print :SUPublicEDKey' "$info")" == "$SPARKLE_PUBLIC_ED_KEY" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print :SUFeedURL' "$info")" == "$repo/releases/latest/download/appcast.xml" ]]

# Refuse to silently rotate keys or publish an older build over the live feed.
status="$(curl --silent --show-error --location --retry 3 --output "$work/previous.xml" \
    --write-out '%{http_code}' "$repo/releases/latest/download/appcast.xml")"
case "$status" in
    200)
        printf '%s' "$SPARKLE_PRIVATE_KEY" | "$tools/sign_update" --ed-key-file - --verify "$work/previous.xml"
        previous="$(xmllint --xpath 'string(/rss/channel/item[1]/*[local-name()="version"])' "$work/previous.xml")"
        if [[ ! "$previous" =~ ^[0-9]+$ ]] || (( previous >= GITHUB_RUN_NUMBER )); then
            echo "Sparkle build $GITHUB_RUN_NUMBER must exceed the published build $previous" >&2
            exit 1
        fi
        ;;
    404) ;; # The release before the first Sparkle build has no feed.
    *) echo "Cannot read previous Sparkle feed (HTTP $status)" >&2; exit 1 ;;
esac

mkdir "$work/updates"
cp "dist/$archive" "$work/updates/"
printf '%s' "$SPARKLE_PRIVATE_KEY" | "$tools/generate_appcast" --ed-key-file - \
    --maximum-deltas 0 --download-url-prefix "$prefix" \
    --full-release-notes-url "$repo/releases/tag/$GITHUB_REF_NAME" \
    -o "$feed" "$work/updates"

printf '%s' "$SPARKLE_PRIVATE_KEY" | "$tools/sign_update" --ed-key-file - --verify "$feed"
field() { xmllint --xpath "string(/rss/channel/$1)" "$feed"; }
[[ "$(field '*[local-name()="bundleIdentifier"]')" == io.github.sha2kyou.capshe ]]
[[ "$(field 'item/*[local-name()="version"]')" == "$GITHUB_RUN_NUMBER" ]]
[[ "$(field 'item/*[local-name()="shortVersionString"]')" == "$VERSION" ]]
[[ "$(field 'item/enclosure/@url')" == "$prefix$archive" ]]
[[ "$(field 'item/enclosure/@length')" == "$(stat -f%z "dist/$archive")" ]]
signature="$(field 'item/enclosure/@*[local-name()="edSignature"]')"
printf '%s' "$SPARKLE_PRIVATE_KEY" | "$tools/sign_update" --ed-key-file - --verify "dist/$archive" "$signature"
cp "$feed" dist/appcast.xml
