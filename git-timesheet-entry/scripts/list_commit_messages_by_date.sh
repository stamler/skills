#!/usr/bin/env bash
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

since="$date_input 00:00:00"
until="$date_input 23:59:59"

log_output="$(git -C "$repo_path" log \
  --since="$since" \
  --until="$until" \
  --reverse \
  --pretty=format:'commit %H%n%B%n<<<END_OF_COMMIT>>>' || true)"

if [[ -z "${log_output//[[:space:]]/}" ]]; then
  echo "No commits found for $date_input."
  exit 0
fi

printf "%s\n" "$log_output"
