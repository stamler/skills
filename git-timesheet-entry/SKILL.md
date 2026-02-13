---
name: git-timesheet-entry
description: Generate a daily timesheet entry from git history. Use when asked to create a timesheet summary for a specific date by listing complete commit messages from midnight to 11:59pm for that date, then writing one imperative, prose-style summary no longer than 80 words in chronological commit order.
---

# Git Timesheet Entry

## Workflow

1. Require a target date in `YYYY-MM-DD` format and an optional repository path.
2. Run `scripts/list_commit_messages_by_date.sh <date> [repo-path]` to collect commits for that date in chronological order.
3. Show the complete commit messages exactly as returned, without truncating text.
4. Write one timesheet entry of 80 words or fewer in imperative style and prose form (no bullet list).
5. Preserve work progression by summarizing in the same order as the commits.
6. If no commits are returned, state that no commits were found and do not invent work.

## Output Format

Use this structure:

`Commit messages:` followed by full commit message text.

`Timesheet entry:` followed by one imperative prose summary (<=80 words).
