# Writing a note

Notes are project skills: `.claude/skills/notes-<topic>/SKILL.md` at the project root. Claude Code loads only each `description` at the start of a session, and opens the rest when it matches the task.

- **Update** the note that covers the topic. One fact lives in one note.
- **Correct** a wrong line in place. Never leave the old version beside the new one.
- **Create** a note only when none covers the topic, even loosely. Prefer a few broad topics.
- Keep `SKILL.md` under about 120 lines. Past that, move detail to `references/<subtopic>.md` beside it and say when to open it.
- A note is only text. The frontmatter has `name` and `description` and nothing else, and the body never uses a skill's command-running syntax (an exclamation mark followed by a command in backticks).

```markdown
---
name: notes-<topic>
description: "Use when working on <topic in plain words>: <the names, screens, tables and business words a future task would mention>. Also use before <the decision this note stops people getting wrong>."
---

# <Topic>

## Rules
- <One rule in one sentence.> (`path/to/file`, checked YYYY-MM-DD)

## Easy to get wrong
- <What was assumed> → <what is true>. (`path/to/file`, checked YYYY-MM-DD)
```

Write rules, not history. Short, plain sentences. Leave out a section that would be empty. Don't commit unless the user asks.
