#!/usr/bin/env bash
# Reads the part of a conversation not read before and asks Claude to update the project's notes.
# Usage: harvest.sh <session id> <transcript> <project root> <state dir>
set -uo pipefail
session=$1 transcript=$2 root=$3 state=$4
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
MAX_CHARS=200000

log() { echo "$(date '+%Y-%m-%d %H:%M') [${session:0:8}] $*"; }
setting() { git -C "$root" config --local "fieldnotes.$1" 2>/dev/null || echo "$2"; }

cd "$root" || exit 1
min_turns=$(setting minTurns 4)
model=$(setting model sonnet)
[[ "$min_turns" =~ ^[0-9]+$ ]] || min_turns=4

offset_file="$state/offsets/$session"
done_lines=$(cat "$offset_file" 2>/dev/null || echo 0)
total_lines=$(wc -l < "$transcript" | tr -d ' ')
(( total_lines > done_lines )) || exit 0

# Only what was said: no tool output, no subagents, no text the app added.
said=$(sed -n "$((done_lines + 1)),${total_lines}p" "$transcript" | jq -c '
    select((.type == "user" or .type == "assistant") and (.isMeta | not) and (.isSidechain | not))
    | {who: .type, text: (.message.content
        | if type == "string" then . else (map(select(.type == "text") | .text) | join("\n")) end
        | gsub("<system-reminder>.*?</system-reminder>"; ""; "m"))}
    | select(.text | test("\\S"))
    | select(.text | test("^\\s*<(local-command|command-name|command-message|task-notification)") | not)')

turns=$(jq -s 'map(select(.who == "user")) | length' <<<"$said")
if (( turns < min_turns )); then
    log "skipped: $turns messages from you (needs $min_turns)"
    exit 0
fi

excerpt=$(jq -rs --argjson max "$MAX_CHARS" 'map("### \(.who)\n\(.text)\n") | join("\n") | .[-$max:]' <<<"$said")
log "reading $turns messages"

# No shell, no network, no MCP. It can read the project and edit only its own notes.
# The transcript goes in on stdin, so no copy of it is written to disk.
if FIELDNOTES_RUNNING=1 claude -p "$(cat "$here/keeper.md")

You are running in the background on a finished conversation, given on stdin. Nobody can answer questions. Today is $(date +%F)." \
    --model "$model" \
    --max-budget-usd 2 \
    --no-session-persistence \
    --strict-mcp-config \
    --setting-sources user \
    --permission-mode dontAsk \
    --tools "Read,Grep,Glob,Edit,Write" \
    --allowedTools "Edit(/.claude/skills/notes-*/**)" \
    --disallowedTools "Read(**/.env*)" \
    <<<"$excerpt"
then
    echo "$total_lines" > "$offset_file"
else
    log "failed: this part is read again if the conversation is resumed"
fi
