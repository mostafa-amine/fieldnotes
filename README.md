# fieldnotes

Project notes that write themselves from your Claude Code conversations.

You tell Claude "no, a cancelled booking still counts toward the limit". It fixes the code. Next week, in a new session, it makes the same mistake.

With fieldnotes, when a conversation ends, a second Claude reads it in the background, keeps the few lasting rules it revealed, **checks each one against your code**, and suggests them to you. The ones you approve become project skills, so every later session can use them.

## Example

In a clinic booking app called Bramble, that correction could become `.claude/skills/notes-bookings/SKILL.md`:

```markdown
---
name: notes-bookings
description: "Use when working on bookings: booking limits, cancellations, rescheduling, the bookings table. Also use before deciding which bookings count toward a patient's limit."
---

# Bookings

## Easy to get wrong
- Cancelled bookings don't count toward the weekly limit → they do, until the week ends. (`app/bookings/limit.py`, checked 2026-12-08)
```

Claude Code loads the description in each new session, and opens the note when the work touches bookings. Commit it and your teammates get it too, without installing anything.

## Install

In Claude Code:

```
/plugin marketplace add mostafa-amine/fieldnotes
/plugin install fieldnotes@fieldnotes
```

Then, in each project where you want it:

```
/fieldnotes:setup
```

It needs `git`, `jq` and `perl`, on Linux, macOS or WSL.

## Commands

| Command | What it does |
|---|---|
| `/fieldnotes:setup` | Turn it on for this project (`/fieldnotes:setup off` turns it off) |
| `/fieldnotes:save` | Save what this conversation settled, now |
| `/fieldnotes:review` | Approve or reject what it suggests. Approved rules become project skills |

## What it keeps

- Things someone already got wrong.
- Business rules the code follows but doesn't explain.
- Behaviour spread over several files.
- Names in the code that mislead.

It drops guesses, work in progress, anything one file already makes obvious, and anything the code disagrees with. It's told never to keep secrets or personal details. Most conversations should leave nothing.

When an existing note turns out wrong, it suggests a correction.

## Before you turn it on

- **It's off until you turn it on**, per project and per person. The switch is a git setting in your clone and is never committed.
- **It reads your conversations.** What you and Claude said is sent to Claude again, without tool output. Nothing goes anywhere else.
- **It uses your Claude plan or API credit.** One run each time a conversation ends or is compacted, if you typed at least one new message. Capped at $2 a run. Sessions started by a script (`claude -p`, the Agent SDK) are skipped.
- **It can't run commands or use the network tools.** It may read the project, except `.env` files, and can't edit anything.
- **Nothing is added without your yes.** Suggestions wait inside `.git/fieldnotes/` until you review them. Read them: it can be wrong.

## Settings

```
git config --local fieldnotes.model opus      # default: sonnet
git config --local fieldnotes.minTurns 4      # default: 1. Higher means fewer runs
```

The log is in `.git/fieldnotes/log`.

## How it works

`SessionEnd` and `PreCompact` hooks start a background `claude -p` run with the new part of the conversation. Its instructions are one readable file: [`scripts/keeper.md`](scripts/keeper.md). A `SessionStart` hook tells you when suggestions are waiting.

Notes are ordinary [project skills](https://code.claude.com/docs/en/skills), so they keep working if you uninstall the plugin. The background run never writes them itself: Claude Code protects `.claude/` from unattended edits, and a skill can run commands, so a person should see it first.

Very long conversations are cut to their last 200,000 characters. A run that fails is tried again only if that conversation is resumed.

## Status

New and early. Bug reports and examples of bad notes are very welcome in the issues.

Run the tests with `tests/run.sh`. They use a fake `claude`, so they cost nothing.

## License

MIT
