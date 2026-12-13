#!/usr/bin/env bash
#
# Run before the source tree is configured: everything here applies to every
# target, so keep device or board specific tweaks in the target's own
# customize.sh instead. The working directory is openwrt/.
#
set -euo pipefail

: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is not set}"

APPS_FILE="$GITHUB_WORKSPACE/common/apps.env"

# Each entry is a single-package repo (Makefile at the root) that cannot be used
# as a feed, so it is cloned straight into package/<name>.
[ -f "$APPS_FILE" ] || exit 0

while IFS= read -r line; do
  case "$line" in
    ''|\#*) continue ;;
  esac

  name="${line%%=*}"
  spec="${line#*=}"
  ref=""
  case "$spec" in
    *@*) ref="${spec##*@}"; spec="${spec%@*}" ;;
  esac

  echo "Cloning $name from $spec${ref:+ at $ref}"
  rm -rf "package/$name"
  if [ -n "$ref" ]; then
    git clone --depth=1 --branch "$ref" "$spec" "package/$name"
  else
    git clone --depth=1 "$spec" "package/$name"
  fi
done < "$APPS_FILE"
