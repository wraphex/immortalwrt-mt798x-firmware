#!/usr/bin/env bash
#
# Local prebuilt packages (common/packages/<name>) pin a version and a tarball
# hash. Follow the newest upstream release instead of the pin: resolve the newest
# tag, download that asset into openwrt/dl/ and rewrite PKG_VERSION/PKG_HASH in the
# copy inside the build tree. The Makefile in this repo stays as the last known
# good pin, which is used when the lookup fails.
#
# Only packages whose source is "<github>/releases/download/<tag>/<asset>" with a
# version independent asset name are handled; anything else is skipped loudly
# instead of guessed at.
#
set -euo pipefail

: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is not set}"
cd "$GITHUB_WORKSPACE/openwrt"
mkdir -p dl

for src in "$GITHUB_WORKSPACE"/common/packages/*/Makefile; do
  [ -f "$src" ] || continue

  name=$(sed -n 's/^PKG_NAME:=//p' "$src" | head -1)
  asset=$(sed -n 's/^PKG_SOURCE:=//p' "$src" | head -1)
  repo=$(sed -n 's|^PKG_SOURCE_URL:=https://github.com/\([^/]*/[^/]*\)/releases/download/.*|\1|p' "$src" | head -1)
  target="package/$name/Makefile"

  if [ -z "$repo" ] || [ -z "$asset" ] || [ ! -f "$target" ]; then
    echo "Skipping $name: not a GitHub release package, or not installed"
    continue
  fi
  case "$asset" in
    *'$('*) echo "Skipping $name: asset name embeds the version"; continue ;;
  esac

  tag=$(gh api "repos/$repo/tags?per_page=100" --jq '.[].name' 2>/dev/null | sed '/^$/d' | sort -V | tail -1 || true)
  if [ -z "$tag" ]; then
    echo "WARNING: $name: cannot resolve the newest tag of $repo, keeping the pinned version" >&2
    continue
  fi

  url="https://github.com/$repo/releases/download/$tag/$asset"
  if [ ! -s "dl/$asset" ]; then
    echo "Downloading $url"
    curl -fsSL -o "dl/$asset" "$url"
  fi

  hash=$(sha256sum "dl/$asset" | cut -d' ' -f1)
  sed -i "s|^PKG_VERSION:=.*|PKG_VERSION:=${tag#v}|; s|^PKG_HASH:=.*|PKG_HASH:=$hash|" "$target"
  echo "Resolved $name: ${tag#v} ($hash)"
done
