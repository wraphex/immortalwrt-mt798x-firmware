#!/usr/bin/env bash
#
# Build the release body and tag from the artifacts produced earlier:
#   upstream-changes.md / repo-changes.md  (collect-provenance.sh)
#   component-versions.md                  (pack-firmware.sh)
# Blocks without content are left out entirely, so the notes never show empty
# sections. Exports: GITHUB_OUTPUT release_tag, status.
#
set -euo pipefail

: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is not set}"
: "${GITHUB_REPOSITORY:?GITHUB_REPOSITORY is not set}"
: "${TARGET_NAME:?TARGET_NAME is not set}"
: "${REPO_URL:?REPO_URL is not set}"
: "${REPO_BRANCH:?REPO_BRANCH is not set}"
: "${UPSTREAM_SHA:?UPSTREAM_SHA is not set}"

RELEASE_TAG=$(date +"%Y.%m.%d-%H%M")-$TARGET_NAME
echo "release_tag=$RELEASE_TAG" >> "$GITHUB_OUTPUT"

case "${TRIGGER:-}" in
  workflow_dispatch) TRIGGER_TEXT="手动触发（@${ACTOR:-unknown}）" ;;
  workflow_call)     TRIGGER_TEXT="自动构建（${UPSTREAM_TAG}）" ;;
  *)                 TRIGGER_TEXT="${TRIGGER:-unknown}" ;;
esac

# A block counts as present when the file exists and holds something besides
# whitespace; collect-provenance.sh leaves the files empty when there is nothing
# to report.
has_content() {
  [ -f "$1" ] && grep -q '[^[:space:]]' "$1"
}

cd "$GITHUB_WORKSPACE"

{
  echo "## 编译来源"
  echo ""
  echo "- 触发方式：${TRIGGER_TEXT}"
  echo "- 运行编号：#${GITHUB_RUN_NUMBER:-?}（[构建日志](${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY}/actions/runs/${GITHUB_RUN_ID:-0})）"

  if has_content upstream-changes.md || has_content repo-changes.md; then
    echo ""
    echo "## 改动"
    if has_content upstream-changes.md; then
      echo ""
      echo "<details>"
      echo "<summary><b>${REPO_URL#https://github.com/}</b> @ ${REPO_BRANCH}（上游源码）</summary>"
      echo ""
      cat upstream-changes.md
      echo ""
      echo "</details>"
    fi
    if has_content repo-changes.md; then
      echo ""
      echo "<details>"
      echo "<summary><b>本仓库</b> ${GITHUB_REPOSITORY#*/}（配置 / 脚本）</summary>"
      echo ""
      cat repo-changes.md
      echo ""
      echo "</details>"
    fi
  fi

  if has_content component-versions.md; then
    echo ""
    cat component-versions.md
  fi

  echo ""
  echo "<!-- upstream-sha:${UPSTREAM_SHA} -->"
  echo "<!-- versions-sha:${VERSIONS_SHA:-unknown} -->"
} > release.txt

echo "status=success" >> "$GITHUB_OUTPUT"
