#!/usr/bin/env bash
# Print the full messages of commits that landed on the default branch
# (main/master) on the given local date, oldest first.
#
# A commit's date is when it landed on the default branch, not when it was
# written. Landing times come from, in order of preference:
#   1. GitHub's push activity log for the branch (needs the gh CLI),
#   2. this machine's reflog for origin/<branch> and <branch>,
#   3. committer dates on the branch (when neither of the above is available).
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: $0 <YYYY-MM-DD> [repo-path]" >&2
  exit 1
fi

date_input="$1"
repo_path="${2:-.}"

if ! [[ "$date_input" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
  echo "Invalid date format: $date_input (expected YYYY-MM-DD)" >&2
  exit 1
fi

if ! date -j -f "%Y-%m-%d" "$date_input" "+%Y-%m-%d" >/dev/null 2>&1; then
  echo "Invalid date value: $date_input" >&2
  exit 1
fi

if ! git -C "$repo_path" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Not a git repository: $repo_path" >&2
  exit 1
fi

g() { git -C "$repo_path" "$@"; }

# Default branch: origin/HEAD, else main, else master.
branch="$(g symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##' || true)"
if [[ -z "$branch" ]]; then
  for candidate in main master; do
    if g rev-parse --verify --quiet "refs/heads/$candidate" >/dev/null ||
      g rev-parse --verify --quiet "refs/remotes/origin/$candidate" >/dev/null; then
      branch="$candidate"
      break
    fi
  done
fi
if [[ -z "$branch" ]]; then
  echo "No main or master branch found in $repo_path" >&2
  exit 1
fi

day_start="$(date -j -f "%Y-%m-%d %H:%M:%S" "$date_input 00:00:00" +%s)"
day_end="$(date -j -f "%Y-%m-%d %H:%M:%S" "$date_input 23:59:59" +%s)"
zero_sha="0000000000000000000000000000000000000000"

# Lines of "<unix-time> <before-sha> <after-sha>", one per update of the branch.
updates=""
source=""

github_repo="$(g remote get-url origin 2>/dev/null |
  sed -nE 's#^(https://github\.com/|git@github\.com:|ssh://git@github\.com/)([^/]+/[^/]+)$#\2#p' |
  sed 's#\.git$##' || true)"

if [[ -n "$github_repo" ]] && command -v gh >/dev/null 2>&1; then
  if activity="$(gh api --paginate \
    "repos/$github_repo/activity?ref=refs/heads/$branch&per_page=100" \
    --jq '.[] | select(.activity_type == "push" or .activity_type == "force_push" or .activity_type == "pr_merge" or .activity_type == "merge_queue_merge") | "\(.timestamp | fromdateiso8601) \(.before) \(.after)"' \
    2>/dev/null)"; then
    updates="$(awk -v s="$day_start" -v e="$day_end" '$1 >= s && $1 <= e' <<<"$activity")"
    source="GitHub push activity for $github_repo $branch"
  fi
fi

if [[ -z "$source" ]]; then
  for ref in "refs/remotes/origin/$branch" "refs/heads/$branch"; do
    if g rev-parse --verify --quiet "$ref" >/dev/null && [[ -n "$(g reflog show "$ref" -n 1 2>/dev/null)" ]]; then
      # Each reflog entry's previous value is the next (older) entry.
      updates="$(g log -g --date=unix --format='%gd %H' "$ref" |
        sed -E 's#^.*@\{([0-9]+)\} #\1 #' |
        awk -v z="$zero_sha" 'NR > 1 { print prev_t, $2, prev_h } { prev_t = $1; prev_h = $2 } END { if (NR) print prev_t, z, prev_h }' |
        awk -v s="$day_start" -v e="$day_end" '$1 >= s && $1 <= e')"
      source="local reflog of $ref"
      break
    fi
  done
fi

# Landed commits, oldest first, each listed once.
commits=""
missing=0
if [[ -n "$source" ]]; then
  while read -r _ before after; do
    [[ -z "${after:-}" || "$after" == "$zero_sha" ]] && continue
    if ! g cat-file -e "$after^{commit}" 2>/dev/null; then
      missing=1
      continue
    fi
    if [[ "$before" == "$zero_sha" ]] || ! g cat-file -e "$before^{commit}" 2>/dev/null; then
      range=("$after" -1)
    else
      range=("$before..$after")
    fi
    commits+="$(g rev-list --reverse "${range[@]}")"$'\n'
  done < <(sort -n <<<"$updates")
  commits="$(awk 'NF && !seen[$0]++' <<<"$commits")"
else
  source="committer dates on $branch (no push history available)"
  ref="$branch"
  g rev-parse --verify --quiet "refs/remotes/origin/$branch" >/dev/null && ref="origin/$branch"
  commits="$(g log --since="$date_input 00:00:00" --until="$date_input 23:59:59" --reverse --format=%H "$ref")"
fi

echo "Source: $source"
if [[ "$missing" -eq 1 ]]; then
  echo "Warning: some pushed commits are missing locally; run 'git fetch' in $repo_path and retry."
fi

if [[ -z "${commits//[[:space:]]/}" ]]; then
  echo "No commits landed on $branch on $date_input."
  exit 0
fi

while read -r sha; do
  [[ -z "$sha" ]] && continue
  g log -1 --format='commit %H%nAuthor: %an%n%n%B%n<<<END_OF_COMMIT>>>' "$sha"
done <<<"$commits"
