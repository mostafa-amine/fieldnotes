---
name: save
description: Save what this conversation settled about the project to its field notes now.
argument-hint: "[what to save, optional]"
disable-model-invocation: true
---

# Save field notes now: $ARGUMENTS

Read `${CLAUDE_PLUGIN_ROOT}/scripts/keeper.md` and follow it on this conversation, with these differences:

- The user is here. If they named something to save, work on that only.
- If a fact they named fails a check (the code disagrees, or it's a secret), don't write it. Say why in one line and let them decide.
