---
name: git-timesheet-entry
description: Generate a daily timesheet entry from git history plus the user's sent Outlook email and Teams messages. Use when asked to create a timesheet summary for a specific date by reading complete messages of the commits that landed on main that day and the messages the user sent from midnight to 11:59pm local time, then writing one imperative, prose-style summary no longer than 80 words in chronological order.
---

# Git Timesheet Entry

## Workflow

1. Require a target date in `YYYY-MM-DD` format and an optional repository path.
2. Collect commits by running `scripts/list_commit_messages_by_date.sh <date> [repo-path]` from this skill's folder (the folder holding this `SKILL.md`, e.g. `~/.claude/skills/git-timesheet-entry/` or `~/.codex/skills/git-timesheet-entry/`). If it is unavailable, fall back to `scripts/list_commit_messages_by_date.sh <date> [repo-path]` in the target repository. Run it once per repository the user names.
   - A commit belongs to the day it landed on the default branch (`main` or `master`), not the day it was written. The script dates commits by GitHub's push log for that branch, falling back to the local reflog and then to committer dates; its `Source:` line says which it used. Work on unmerged branches is not counted.
   - Skip automated commits such as GitHub Action version bumps.
   - If the script warns that pushed commits are missing locally, run `git fetch` in that repository and retry.
3. Collect Outlook and Teams activity with whatever Microsoft 365 tools are available (see below). If no such tools are available or they fail, say so in one short note after the entry and continue with git only.
4. Use the complete commit messages and message contents internally and do not print or expose them in output.
5. Merge commits and messages into one timeline ordered by time, and group related items (a commit and the Teams thread about it) into one piece of work.
6. Write one timesheet entry of 80 words or fewer in imperative style and prose form (no bullet list).
7. Preserve work progression by summarizing in the same order as the timeline.
8. If no commits and no messages are found, state that nothing was found and do not invent work.

## Outlook and Teams

- Identify the signed-in user first (for example `get_me`), so only their own messages are kept.
- Cover the whole local day, midnight to 11:59pm in the user's time zone. Search results report UTC timestamps; convert them and drop anything outside the local day.
- Outlook: search the `Sent Items` folder with the date range and no query, paging until all results are read. Read a full email only when its subject does not show what the work was.
- Teams: search chat and channel messages with query `*`, the user as `sender`, and the date range, paging until all results are read. Read the surrounding chat only when a message makes no sense alone.
- Count only what the user sent: emails, replies, and Teams messages. Ignore mail and messages they only received, automated notifications, and calendar responses such as "Accepted:" unless the meeting itself is the work.
- Summarize messages as the work they show (coordinating an archive dry run, helping a colleague set up a tool), never by quoting them or naming private details.

## Output Format

Return only one line:

`Timesheet entry:` followed by one imperative prose summary (<=80 words).
