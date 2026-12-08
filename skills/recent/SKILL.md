---
name: recent
description: Show what fieldnotes recently learned in this project and which notes wait for review.
disable-model-invocation: true
---

# Recent field notes

1. Is it on: `git config --local fieldnotes.enabled`. If not `true`, say so and point to `/fieldnotes:setup`.
2. Waiting for review: `git status --short --untracked-files=all -- '.claude/skills/notes-*'` and `git diff HEAD -- '.claude/skills/notes-*'`; read untracked notes directly.
3. Recent runs: the last 60 lines of `$(git rev-parse --path-format=absolute --git-common-dir)/fieldnotes/log`.

Reply in this order, leaving out what is empty:
- notes waiting for review, one line per fact added, corrected or removed;
- how many recent conversations had nothing to keep or were skipped;
- any failed run and its reason.

Change nothing unless the user asks. If they reject a fact, remove that line from its note.
