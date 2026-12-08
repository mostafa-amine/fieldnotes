#!/usr/bin/env bash
# SessionStart hook: tells the user when suggestions wait for review.
set -uo pipefail
[[ -n "${FIELDNOTES_RUNNING:-}" ]] && exit 0
command -v jq >/dev/null || exit 0
cwd=$(jq -r '.cwd // ""')
common=$(git -C "$cwd" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || exit 0
shopt -s nullglob
drafts=("$common"/fieldnotes/drafts/*.md)
n=${#drafts[@]}
(( n > 0 )) || exit 0
jq -nc --arg m "fieldnotes: suggestions from $n conversation(s) to review. Type /fieldnotes:review" '{systemMessage: $m}'
