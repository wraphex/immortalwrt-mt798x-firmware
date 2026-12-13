#!/usr/bin/env bash
#
# Compile the firmware. On parallel failure, fall back to single-threaded and
# finally to a verbose single-threaded build for logs.
# Exports: GITHUB_ENV DEVICE_SLUG / FILE_DATE, GITHUB_OUTPUT status.
#
set -euo pipefail

: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is not set}"
cd "$GITHUB_WORKSPACE/openwrt"

echo "Compiling with $(nproc) threads"
make -j"$(nproc)" || make -j1 || make -j1 V=s

DEVICE=$(grep '^CONFIG_TARGET.*DEVICE.*=y' .config | sed -r 's/.*DEVICE_(.*)=y/\1/' | head -1 || true)
{
  echo "DEVICE_SLUG=${DEVICE:-unknown}"
  echo "FILE_DATE=_$(date +%Y%m%d%H%M)"
} >> "$GITHUB_ENV"
echo "status=success" >> "$GITHUB_OUTPUT"
