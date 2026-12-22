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
  depends_on macos: ">= :sonoma"

  app "$product.app"
end
EOF

# Use the current file SHA on updates so a simultaneous edit fails cleanly.
path="repos/$tap/contents/Casks"
sha="$(gh api "$path" --jq ".[] | select(.name == \"$cask.rb\") | .sha")"
args=()
if [[ -n "$sha" ]]; then
  args+=(-f "sha=$sha")
fi
gh api --method PUT "$path/$cask.rb" --silent \
  -f "message=Update $product to $version" \
  -f "content=$(base64 -w 0 "$cask.rb")" "${args[@]}"
