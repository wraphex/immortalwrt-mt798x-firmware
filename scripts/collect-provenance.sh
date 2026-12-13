#!/usr/bin/env bash
#
# Write the change lists used by the release notes:
#   upstream-changes.md  commits between the previous build's upstream SHA and the current one
#   repo-changes.md      commits between the last release of this target and the current repo HEAD
#
# A file is left empty when there is nothing to report, so release-notes.sh can
# drop the corresponding block instead of printing a "nothing changed" filler.
# Per-target state comes from that target's last release body, which carries
# <!-- upstream-sha:... --> and <!-- versions-sha:... -->.
#
set -uo pipefail

: "${UPSTREAM_REPO:?UPSTREAM_REPO is not set}"
: "${TARGET_NAME:?TARGET_NAME is not set}"
: "${TARGET_DIR:?TARGET_DIR is not set}"
: "${GITHUB_REPOSITORY:?GITHUB_REPOSITORY is not set}"
: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is not set}"

api() { gh api "$1" --jq "$2" 2>/dev/null || true; }

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=./target-env.sh
. "$SCRIPT_DIR/target-env.sh"

cd "$GITHUB_WORKSPACE/openwrt" || exit 1
UPSTREAM_SHA=$(git rev-parse HEAD)

# dependency versions decide, together with the upstream commit, whether a
# rebuild is needed
TRACK_SHA=$(versions_state_hash "$GITHUB_WORKSPACE/$TARGET_DIR") || TRACK_SHA="unknown"
{
  echo "UPSTREAM_SHA=$UPSTREAM_SHA"
  echo "VERSIONS_SHA=$TRACK_SHA"
} >> "$GITHUB_ENV"

RELEASES=$(gh api "repos/$GITHUB_REPOSITORY/releases?per_page=100" 2>/dev/null || echo '[]')
release_field() {
  printf '%s' "$RELEASES" | jq -r --arg suffix "-$TARGET_NAME" --arg field "$1" \
    '[.[] | select(.tag_name | endswith($suffix))][0] | .[$field] // empty'
}
LAST_TAG=$(release_field tag_name)
LAST_BODY=$(release_field body)
PREV_SHA=$(printf '%s' "$LAST_BODY" | grep -oE 'upstream-sha:[0-9a-f]{7,40}' | head -1 | cut -d: -f2 || true)

UPSTREAM_CHANGES="$GITHUB_WORKSPACE/upstream-changes.md"
if [ -n "$PREV_SHA" ] && [ "$PREV_SHA" != "$UPSTREAM_SHA" ]; then
  api "repos/$UPSTREAM_REPO/compare/${PREV_SHA}...${UPSTREAM_SHA}" \
    '.commits | reverse | .[] | "- `" + (.sha[0:7]) + "` " + (.commit.message | split("\n")[0])' \
    | head -30 > "$UPSTREAM_CHANGES"
else
  : > "$UPSTREAM_CHANGES"
fi

REPO_CHANGES="$GITHUB_WORKSPACE/repo-changes.md"
REPO_SHA=$(git -C "$GITHUB_WORKSPACE" rev-parse HEAD)
if [ -n "$LAST_TAG" ] && [ -n "$REPO_SHA" ]; then
  api "repos/$GITHUB_REPOSITORY/compare/${LAST_TAG}...${REPO_SHA}" \
    '.commits | reverse | .[] | "- " + (.commit.message | split("\n")[0])' \
    | head -20 > "$REPO_CHANGES"
else
  : > "$REPO_CHANGES"
fi

echo "upstream changes:"
cat "$UPSTREAM_CHANGES"
echo "repo changes:"
cat "$REPO_CHANGES"
