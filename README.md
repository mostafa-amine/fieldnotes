# fieldnotes

Project notes that write themselves from your Claude Code conversations.

You tell Claude "no, a cancelled booking still counts toward the limit". It fixes the code. Next week, in a new session, it makes the same mistake.

With fieldnotes, when a conversation ends, a second Claude reads it in the background, keeps the few lasting rules it revealed, **checks each one against your code**, and writes them where future sessions can find them.

## Example

In a clinic booking app called Bramble, that correction could become `fieldnotes/bookings.md`:

```markdown
---
description: Bookings: booking limits, cancellations, rescheduling, the bookings table. Read before deciding which bookings count toward a patient's limit.
---

# Bookings

## Easy to get wrong
- Cancelled bookings don't count toward the weekly limit → they do, until the week ends. (`app/bookings/limit.py`, checked 2026-12-08)
```

Each new session is shown the list of notes, and opens this one when the work touches bookings.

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
| `/fieldnotes:recent` | See what it learned and what waits for your review |

## What it keeps

- Things someone already got wrong.
- Business rules the code follows but doesn't explain.
- Behaviour spread over several files.
- Names in the code that mislead.

It drops guesses, work in progress, anything one file already makes obvious, and anything the code disagrees with. It's told never to keep secrets or personal details. Most conversations should leave nothing.

When an existing note turns out wrong, it's corrected in place.

## Before you turn it on

- **It's off until you turn it on**, per project and per person. The switch is a git setting in your clone and is never committed.
- **It reads your conversations.** What you and Claude said is sent to Claude again, without tool output. Nothing goes anywhere else.
- **It uses your Claude plan or API credit.** One run per finished or compacted conversation with at least 4 messages from you, capped at $2 a run.
- **It can't run commands or use the network tools.** It may read the project, except `.env` files, and edit only `fieldnotes/`.
- **It never commits.** Notes show up as ordinary changes. Read them before you commit: it can be wrong.

## Settings

```
git config --local fieldnotes.model opus      # default: sonnet
git config --local fieldnotes.minTurns 8      # default: 4
```

The log is in `.git/fieldnotes/log`.

## How it works

`SessionEnd` and `PreCompact` hooks start a background `claude -p` run with the new part of the conversation. Its instructions are one readable file: [`scripts/keeper.md`](scripts/keeper.md). A `SessionStart` hook shows each new session the notes' one-line descriptions.

Notes are plain Markdown in your project, not Claude skills, on purpose: a skill can run commands, and a file written in the background shouldn't be able to.

Very long conversations are cut to their last 200,000 characters. A run that fails is tried again only if that conversation is resumed.

## Status

New and early. Bug reports and examples of bad notes are very welcome in the issues.

Run the tests with `tests/run.sh`. They use a fake `claude`, so they cost nothing.

## License

MIT
