#!/usr/bin/env bash
# SessionStart hook: tells the session which notes exist. Only the one-line descriptions are
# loaded; Claude opens a note when a task needs it.
set -uo pipefail
[[ -n "${FIELDNOTES_RUNNING:-}" ]] && exit 0
command -v jq >/dev/null || exit 0
cwd=$(jq -r '.cwd // ""')
root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0

list=""
for note in fieldnotes/*.md; do
    [[ -f "$note" ]] || continue
    about=$(sed -n '1,10s/^description: *//p' "$note" | head -1)
    list+="- $note: ${about:0:400}"$'\n'
done
[[ -n "$list" ]] || exit 0
echo "This project has field notes: rules about how it works, learned in earlier sessions. Before working on a topic below, read its note. If a note and the code disagree, trust the code and tell the user."
echo "${list:0:8000}"
