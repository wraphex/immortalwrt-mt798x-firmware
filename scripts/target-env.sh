#!/usr/bin/env bash
#
# Sourceable helper, not meant to be executed on its own:
#
#   . scripts/target-env.sh
#   target_load rax3000m         # REPO_URL, REPO_BRANCH, UPSTREAM_REPO, TARGET_NAME
#   target_repos rax3000m        # <name><TAB><owner/repo><TAB><ref> per dependency
#   versions_state_hash rax3000m # one hash over the current version of every dependency
#
# Versions decide whether a rebuild is needed, and they come from declared tags:
# a pinned ref is used verbatim, otherwise the newest tag of the repository. No
# commit hashes, no guessed file paths: the repositories themselves are read from
# common/feeds.extra, the target's feeds.extra and common/apps.env.
#
# Absolute by default so the helpers work from any working directory.
COMMON_DIR="${COMMON_DIR:-${GITHUB_WORKSPACE:-.}/common}"

target_load() {
  local dir="${1:?target directory required}"
  local env_file="$dir/target.env"

  if [ ! -f "$env_file" ]; then
    echo "ERROR: $env_file not found" >&2
    return 1
  fi

  REPO_URL=""
  REPO_BRANCH=""
  # shellcheck source=/dev/null
  . "$env_file"

  : "${REPO_URL:?REPO_URL missing in $env_file}"
  : "${REPO_BRANCH:?REPO_BRANCH missing in $env_file}"

  # owner/name form, as the GitHub API expects it
  UPSTREAM_REPO="${REPO_URL#https://github.com/}"
  UPSTREAM_REPO="${UPSTREAM_REPO%.git}"
  TARGET_NAME=$(basename "$dir")

  export REPO_URL REPO_BRANCH UPSTREAM_REPO TARGET_NAME
}

# Feeds are "<kind> <name> <url>[;<branch>|^<commit>]"; apps are
# "<name>=<url>[@<tag>]". Only GitHub URLs are tracked. The optional pin is
# carried through as the version; a branch means "follow releases", so the
# version is the repository's newest tag.
target_repos() {
  local dir="${1:?target directory required}"
  local file line

  for file in "$COMMON_DIR/feeds.extra" "$dir/feeds.extra"; do
    [ -f "$file" ] || continue
    awk '$1 ~ /^src-[a-z-]+$/ && $3 ~ /^https:\/\/github\.com\// {
           url = $3; ref = ""
           # "^<commit>" pins the feed, ";<branch>" only selects a branch
           if (match(url, /\^/)) { ref = substr(url, RSTART + 1); url = substr(url, 1, RSTART - 1) }
           sub(/;.*/, "", url)
           sub(/^https:\/\/github\.com\//, "", url); sub(/\.git$/, "", url)
           printf "%s\t%s\t%s\n", $2, url, ref
         }' "$file"
  done

  file="$COMMON_DIR/apps.env"
  [ -f "$file" ] || return 0
  while IFS= read -r line; do
    case "$line" in
      ''|\#*|*=) continue ;;
    esac
    name="${line%%=*}"
    spec="${line#*=}"
    ref=""
    case "$spec" in
      *@*) ref="${spec##*@}"; spec="${spec%@*}" ;;
    esac
    case "$spec" in
      https://github.com/*) ;;
      *) continue ;;
    esac
    printf '%s\t%s\t%s\n' "$name" \
      "$(printf '%s' "${spec#https://github.com/}" | sed 's/\.git$//')" "$ref"
  done < "$file"

  # Local prebuilt packages: the upstream repo is the one their release URL points
  # at, so following its newest tag tells us whether the packaged binary changed.
  local mk
  for mk in "$COMMON_DIR"/packages/*/Makefile; do
    [ -f "$mk" ] || continue
    name=$(sed -n 's/^PKG_NAME:=//p' "$mk" | head -1)
    repo=$(sed -n 's|^PKG_SOURCE_URL:=https://github.com/\([^/]*/[^/]*\)/releases/download/.*|\1|p' "$mk" | head -1)
    if [ -n "$name" ] && [ -n "$repo" ]; then
      printf '%s\t%s\t\n' "$name" "$repo"
    fi
  done
}

# Dedup key: one hash over the current version of every dependency, so only a
# version change counts as a reason to rebuild. Non-zero when a version cannot be
# read, so callers rebuild instead of silently pretending nothing changed.
versions_state_hash() {
  local dir="${1:?target directory required}"
  local name repo ref version state="" rc=0

  while IFS=$'\t' read -r name repo ref; do
    if [ -n "$ref" ]; then
      version="$ref"
    elif tags=$(gh api "repos/$repo/tags?per_page=100" --jq '.[].name' 2>/dev/null); then
      version=$(printf '%s\n' "$tags" | sed '/^$/d' | sort -V | tail -1)
      if [ -z "$version" ]; then
        version="none"
      fi
    else
      version="unknown"
      rc=1
    fi
    echo "Dependency $name ($repo): $version" >&2
    state+="$name=$version;"
  done < <(target_repos "$dir")

  printf '%s' "$state" | sha1sum | cut -d' ' -f1
  return "$rc"
}
