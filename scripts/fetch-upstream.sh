#!/usr/bin/env bash
#
# Clone the upstream firmware source into /workdir/openwrt and symlink it into
# $GITHUB_WORKSPACE so later scripts can reach it with a relative openwrt/ path.
# Exports: UPSTREAM_SHA (used by the release notes).
#
set -euo pipefail

: "${REPO_URL:?REPO_URL is not set}"
: "${REPO_BRANCH:?REPO_BRANCH is not set}"
: "${GITHUB_WORKSPACE:=/workdir/workspace}"

WORKDIR="${WORKDIR:-/workdir}"
cd "$WORKDIR"
df -hT "$PWD"

git clone --depth 1 "$REPO_URL" -b "$REPO_BRANCH" openwrt
ln -sf "$WORKDIR/openwrt" "$GITHUB_WORKSPACE/openwrt"

cd openwrt
{
  echo "UPSTREAM_SHA=$(git rev-parse HEAD)"
} >> "$GITHUB_ENV"
