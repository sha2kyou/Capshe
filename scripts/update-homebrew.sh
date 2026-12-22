#!/usr/bin/env bash
# Publish just this product's cask. No workflow is required in the tap repo.
set -euo pipefail

product="${1:?Missing product name}"
version="${2:?Missing version}"
cask="$(printf '%s' "$product" | tr '[:upper:]' '[:lower:]' | tr -d ' ')"
tap="$GITHUB_REPOSITORY_OWNER/homebrew-tap"
tag_prefix="${GITHUB_REF_NAME%"$version"}"
checksum="$(awk 'NR == 1 { print $1 }' "dist/$product-$version-macos.dmg.sha256")"
[[ "$checksum" =~ ^[0-9a-f]{64}$ ]] || { echo "Invalid DMG checksum" >&2; exit 1; }

cat > "$cask.rb" <<EOF
cask "$cask" do
  version "$version"
  sha256 "$checksum"

  url "https://github.com/$GITHUB_REPOSITORY/releases/download/${tag_prefix}#{version}/$product-#{version}-macos.dmg"
  name "$product"
  desc "Menu bar screen capture, annotation and recording"
  homepage "https://github.com/$GITHUB_REPOSITORY"

  auto_updates true
  depends_on arch: :arm64
  depends_on macos: ">= :tahoe"

  app "$product.app"
end
EOF

# The first PUT creates Casks/ as well. Existing files require their current SHA.
path="repos/$tap/contents/Casks/$cask.rb"
args=()
if sha="$(gh api "$path" --jq '.sha' 2>&1)"; then
  args+=(-f "sha=$sha")
elif [[ "$sha" != *"(HTTP 404)"* ]]; then
  printf '%s\n' "$sha" >&2
  exit 1
fi
gh api --method PUT "$path" --silent \
  -f "message=Update $product to $version" \
  -f "content=$(base64 -w 0 "$cask.rb")" "${args[@]}"
