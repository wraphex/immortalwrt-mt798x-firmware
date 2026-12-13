#!/usr/bin/env bash
#
# Decide which targets still need a build. A target counts as up to date when its
# latest release records the same upstream commit and the same dependency
# versions, so the markers written by release-notes.sh are the dedup state (no
# cache needed). Firmware commits and package versions are the only triggers.
#
# Exports: GITHUB_OUTPUT pending, a JSON array of {target, latest_tag}.
#
set -uo pipefail

: "${GITHUB_REPOSITORY:?GITHUB_REPOSITORY is not set}"
: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is not set}"

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=./target-env.sh
. "$SCRIPT_DIR/target-env.sh"

command -v jq >/dev/null || { echo "ERROR: jq is required" >&2; exit 1; }

cd "$GITHUB_WORKSPACE"

OUT=$(mktemp)
trap 'rm -f "$OUT"' EXIT

# release bodies are small; 100 is plenty of history to find the last one per target
RELEASES=$(gh api "repos/$GITHUB_REPOSITORY/releases?per_page=100" 2>/dev/null || echo '[]')

for env_file in */target.env; do
  [ -f "$env_file" ] || continue
  target_dir=$(dirname "$env_file")

  (
    set -e
    target_load "$target_dir"

    sha=$(gh api "repos/$UPSTREAM_REPO/commits/$REPO_BRANCH" --jq .sha 2>/dev/null || true)
    if [ -z "$sha" ]; then
      echo "WARNING: $TARGET_NAME: cannot read the upstream commit, skipping"
      exit 0
    fi

    core_marker=$(versions_state_hash "$target_dir") || {
      echo "WARNING: $TARGET_NAME: cannot read a dependency version, rebuilding"
      core_marker="unknown"
    }

    # the release body stores the full SHA, the tag marker shows the short one
    version="$(printf '%s' "$sha" | cut -c1-12)${core_marker:+@$(printf '%s' "$core_marker" | cut -c1-8)}"

    body=$(printf '%s' "$RELEASES" | jq -r --arg suffix "-$TARGET_NAME" \
      '[.[] | select(.tag_name | endswith($suffix))][0].body // empty') \
      || { echo "WARNING: $TARGET_NAME: cannot read the last release, rebuilding"; printf '%s\t%s\n' "$TARGET_NAME" "$version" >> "$OUT"; exit 0; }
    done_sha=$(printf '%s' "$body" | grep -oE 'upstream-sha:[0-9a-f]{7,40}' | head -1 | cut -d: -f2 || true)
    done_core=$(printf '%s' "$body" | grep -oE 'versions-sha:[0-9a-f]*' | head -1 | cut -d: -f2 || true)

    if [ "$done_sha" = "$sha" ] && [ "$done_core" = "$core_marker" ]; then
      echo "$TARGET_NAME: up to date ($version)"
    else
      echo "$TARGET_NAME: needs a build ($version, last build ${done_sha:-none}/${done_core:-none})"
      printf '%s\t%s\n' "$TARGET_NAME" "$version" >> "$OUT"
    fi
  )
done

if [ -s "$OUT" ]; then
  json=$(awk -F'\t' 'NF==2 {printf "%s{\"target\":\"%s\",\"latest_tag\":\"%s\"}", (n++?",":""), $1, $2}' "$OUT")
  echo "pending=[$json]" >> "$GITHUB_OUTPUT"
  echo "Pending: [$json]"
else
  echo "pending=[]" >> "$GITHUB_OUTPUT"
  echo "All targets are up to date."
fi
