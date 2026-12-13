#!/usr/bin/env bash
#
# Collect the firmware outputs: gather component versions first (build_dir must
# still exist), then wipe the source tree except bin/, bundle the packages into
# the target dir and export FIRMWARE.
#
set -euo pipefail

: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is not set}"
cd "$GITHUB_WORKSPACE/openwrt"

collect_versions() {
  local linux_ver distrib_desc nikki_ver oxidns_ver
  linux_ver=$(ls -d build_dir/target-*/linux-*/linux-6.* 2>/dev/null | sed -n '1s#.*/linux-\([0-9.]*\)#\1#p' || true)
  distrib_desc=$(sed -n 's/^DISTRIB_DESCRIPTION="\(.*\)"/\1/p' bin/targets/*/*/version.buildinfo 2>/dev/null | head -1 || true)
  nikki_ver=$(grep -m1 -oP '^PKG_VERSION:=\K.*' feeds/nikki_rs/nikki-rs/Makefile 2>/dev/null | tr -d ' \r' || true)
  oxidns_ver=$(grep -m1 -oP '^PKG_VERSION:=\K.*' package/oxidns/Makefile 2>/dev/null | tr -d ' \r' || true)

  # Slugs feed the artifact name: system, kernel and device. The release body
  # itself carries no firmware info, so it is kept in the filename instead.
  {
    echo "DISTRIB_SLUG=$(printf '%s' "$distrib_desc" | sed -E 's/[^A-Za-z0-9._-]+/-/g; s/^-+|-+$//g')"
    echo "LINUX_SLUG=${linux_ver:+linux-}$linux_ver"
  } >> "$GITHUB_ENV"

  {
    echo "### 组件版本"
    echo ""
    echo "| 组件 | 版本 |"
    echo "| --- | --- |"
    echo "| 内核 | ${linux_ver:-unknown} |"
    echo "| oxidns | ${oxidns_ver:-unknown} |"
    echo "| nikki-rs | ${nikki_ver:-unknown} |"
  } > "$GITHUB_WORKSPACE/component-versions.md"
}

collect_versions

# Keep only bin/ to free the disk for the target artifacts
find . -maxdepth 1 -mindepth 1 ! -name bin -exec rm -rf {} +
df -hT "$PWD"

tar -zcvf AllPackages.tar.gz bin/packages
cp AllPackages.tar.gz bin/targets/*/*/

cd bin/targets/*/*
rm -rf packages config.buildinfo feeds.buildinfo sha256sums version.buildinfo

echo "FIRMWARE=$PWD" >> "$GITHUB_ENV"
echo "status=success" >> "$GITHUB_OUTPUT"
