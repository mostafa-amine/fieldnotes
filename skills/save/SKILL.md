---
name: save
description: Save what this conversation settled about the project as a project skill now.
argument-hint: "[what to save, optional]"
disable-model-invocation: true
---

# Save field notes now: $ARGUMENTS

1. Follow `${CLAUDE_PLUGIN_ROOT}/scripts/keeper.md` on this conversation. If the user named something to save, work on that only.
2. If a fact they named fails a check (the code disagrees, or it's a secret), don't write it. Say why in one line and let them decide.
3. If they named what to save, write it. Otherwise show the facts you'd keep and ask first.
4. Write following `${CLAUDE_PLUGIN_ROOT}/scripts/writing.md`, then say which notes changed.
