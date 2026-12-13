#!/usr/bin/env bash
#
# Append feeds to the upstream feeds.conf.default, then update and install every
# feed. common/feeds.extra holds feeds shared by all targets, the target's own
# feeds.extra adds target specific ones. Appending instead of replacing the file
# keeps us in sync when upstream adds, removes or renames feeds.
#
set -euo pipefail

: "${TARGET_DIR:?TARGET_DIR is not set}"
: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is not set}"

cd "$GITHUB_WORKSPACE/openwrt"

add_feeds() {
  local file="$1" line
  [ -s "$file" ] || return 0
  while read -r line; do
    case "$line" in
      ''|\#*) continue ;;
    esac
    if grep -qF "$line" feeds.conf.default; then
      echo "Feed already present, skipping: $line"
    else
      echo "Adding feed: $line"
      echo "$line" >> feeds.conf.default
    fi
  done < "$file"
}

add_feeds "$GITHUB_WORKSPACE/common/feeds.extra"
add_feeds "$GITHUB_WORKSPACE/$TARGET_DIR/feeds.extra"

./scripts/feeds update -a
./scripts/feeds install -a
