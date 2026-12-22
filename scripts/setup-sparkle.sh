#!/usr/bin/env bash
# Run once on the maintainer's Mac. Keep the signing key in Keychain.
set -euo pipefail
cd "$(dirname "$0")/.."
repo=sha2kyou/Capshe
account=io.github.sha2kyou.capshe
[[ "$(uname -s)" == Darwin ]] || { echo 'Run this script on macOS' >&2; exit 1; }
names="$(gh secret list --repo "$repo" --json name --jq '.[].name')"
if grep -qx SPARKLE_PRIVATE_KEY <<< "$names"; then
    echo "SPARKLE_PRIVATE_KEY already exists in $repo. Leaving it unchanged."
    exit 0
fi
swift package resolve
tool=.build/artifacts/sparkle/Sparkle/bin/generate_keys
umask 077
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
"$tool" --account "$account"
"$tool" --account "$account" -x "$work/secret"
gh secret set SPARKLE_PRIVATE_KEY --repo "$repo" < "$work/secret"
echo "Configured Sparkle for $repo. Keep the $account key in your login keychain."
