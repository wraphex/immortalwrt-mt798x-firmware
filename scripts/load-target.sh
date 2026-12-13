#!/usr/bin/env bash
#
# Load the selected target directory and publish its source tree, branch and
# tracked core to the following workflow steps.
#
set -euo pipefail

: "${TARGET_DIR:?TARGET_DIR is not set}"
: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is not set}"

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=./target-env.sh
. "$SCRIPT_DIR/target-env.sh"

target_load "$GITHUB_WORKSPACE/$TARGET_DIR"

{
  echo "REPO_URL=$REPO_URL"
  echo "REPO_BRANCH=$REPO_BRANCH"
  echo "UPSTREAM_REPO=$UPSTREAM_REPO"
  echo "TARGET_NAME=$TARGET_NAME"
} >> "$GITHUB_ENV"

echo "Target $TARGET_NAME builds $UPSTREAM_REPO @ $REPO_BRANCH"
