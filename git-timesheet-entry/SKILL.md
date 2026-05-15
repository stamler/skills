---
name: git-timesheet-entry
description: Generate a daily timesheet entry from git history. Use when asked to create a timesheet summary for a specific date by reading complete commit messages from midnight to 11:59pm for that date, then writing one imperative, prose-style summary no longer than 80 words in chronological commit order.
---

# Git Timesheet Entry

## Workflow

1. Require a target date in `YYYY-MM-DD` format and an optional repository path.
2. Prefer running `~/.codex/skills/git-timesheet-entry/scripts/list_commit_messages_by_date.sh <date> [repo-path]` (preferred global skill path).
3. If unavailable, fallback to `scripts/list_commit_messages_by_date.sh <date> [repo-path]` in the target repository.
4. Use the complete commit messages internally and do not print or expose them in output.
5. Write one timesheet entry of 80 words or fewer in imperative style and prose form (no bullet list).
6. Preserve work progression by summarizing in the same order as the commits.
7. If no commits are returned, state that no commits were found and do not invent work.

## Output Format

Return only one line:

`Timesheet entry:` followed by one imperative prose summary (<=80 words).
