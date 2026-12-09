#!/usr/bin/env bash
# Usage: tools/sync-upstream-agents.sh [--update] [REF]
# Diffs cachix/devenv AGENTS.md and .agents/skills/ between the sha recorded in
# .agents/skills/UPSTREAM and REF (default: main). Exit 0 if unchanged, 1 if changed.
# --update records the new sha in UPSTREAM after printing the diff.
set -euo pipefail

repo=cachix/devenv
update=0
ref=main
for arg in "$@"; do
  case "$arg" in
    --update) update=1 ;;
    *) ref=$arg ;;
  esac
done

root=$(git rev-parse --show-toplevel)
file=$root/.agents/skills/UPSTREAM
old=$(tr -d '[:space:]' <"$file")
new=$(gh api "repos/$repo/commits/$ref" --jq .sha)

if [ "$old" = "$new" ]; then
  echo "no upstream changes since $old"
  exit 0
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

list() {
  gh api "repos/$repo/git/trees/$1?recursive=1" \
    --jq '.tree[] | select(.type == "blob") | .path' |
    grep -E '^(AGENTS\.md|\.agents/skills/.+)$' | sort || true
}

fetch() {
  local sha=$1 path=$2 out=$3
  mkdir -p "$(dirname "$out")"
  gh api -H 'Accept: application/vnd.github.raw' "repos/$repo/contents/$path?ref=$sha" >"$out"
}

list "$old" >"$work/old.list"
list "$new" >"$work/new.list"

changed=0
while read -r path; do
  in_old=0
  in_new=0
  grep -qxF "$path" "$work/old.list" && in_old=1
  grep -qxF "$path" "$work/new.list" && in_new=1
  if [ "$in_old" = 1 ]; then
    fetch "$old" "$path" "$work/old/$path"
  else
    mkdir -p "$work/old/$(dirname "$path")"
    : >"$work/old/$path"
  fi
  if [ "$in_new" = 1 ]; then
    fetch "$new" "$path" "$work/new/$path"
  else
    mkdir -p "$work/new/$(dirname "$path")"
    : >"$work/new/$path"
  fi
  [ "$in_old" = 0 ] && echo "added upstream: $path"
  [ "$in_new" = 0 ] && echo "removed upstream: $path"
  if ! diff -u --label "a/$path" --label "b/$path" "$work/old/$path" "$work/new/$path"; then
    changed=1
  fi
done < <(sort -u "$work/old.list" "$work/new.list")

if [ "$update" = 1 ]; then
  printf '%s\n' "$new" >"$file"
  echo "UPSTREAM updated to $new"
fi

if [ "$changed" = 0 ]; then
  echo "no upstream changes since $old (head moved to $new)"
  exit 0
fi
exit 1
