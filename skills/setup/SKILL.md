---
name: setup
description: Turn fieldnotes on or off for the current project, or change its settings.
argument-hint: "[on | off]"
disable-model-invocation: true
---

# Fieldnotes setup: $ARGUMENTS

The switch is a git setting in this clone. It's never committed, so each person chooses for themselves.

**off:** run `git config --local fieldnotes.enabled false`, say it's off and that existing notes stay. Stop.

**on, or no argument:**
1. Check this is a git project (`git rev-parse --show-toplevel`) and that `jq` and `perl` are installed. If something is missing, say what and stop.
2. Check notes can be committed: `git check-ignore -q .claude/skills/notes-example/SKILL.md`. If that succeeds, notes are ignored by git. Tell the user they will still work on this machine but can't be reviewed or shared through git, and name the ignore rule (`git check-ignore -v ...`). Don't change the ignore file unless asked.
3. Tell the user, before switching it on:
   - when a conversation here ends or is compacted, even after one message, a background Claude reads what was said, checks it against the code and saves suggestions inside `.git`. It can't change the project;
   - each run uses their Claude plan or API credit, with a spending cap of $2 per run;
   - a suggestion becomes a project skill only when they approve it in `/fieldnotes:review`.
4. If they typed `on`, that is their yes. Otherwise ask. On yes, run `git config --local fieldnotes.enabled true`.
5. Say it's on, and that a new session will say when there is something to review.

Settings, only if asked: `git config --local fieldnotes.model <model>` (default `sonnet`) and `git config --local fieldnotes.minTurns <n>` (default 1, the fewest new messages from the user worth reading; a higher number means fewer runs).
