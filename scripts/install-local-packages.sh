#!/usr/bin/env bash
#
# Copy local packages into the source tree: everything from common/packages/ plus
# any package directory the target ships itself. A local package is a directory
# containing a Makefile, and ends up as package/<name> in the build tree.
#
set -euo pipefail

: "${TARGET_DIR:?TARGET_DIR is not set}"
: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is not set}"

cd "$GITHUB_WORKSPACE/openwrt"
mkdir -p package

install_packages() {
  local src="$1" pkg name
  [ -d "$src" ] || return 0
  for pkg in "$src"/*/; do
    [ -f "$pkg/Makefile" ] || continue
    name=$(basename "$pkg")
    echo "Installing local package: $name"
    rm -rf "package/$name"
    cp -r "$pkg" "package/$name"
  done
}

install_packages "$GITHUB_WORKSPACE/common/packages"
install_packages "$GITHUB_WORKSPACE/$TARGET_DIR/packages"
