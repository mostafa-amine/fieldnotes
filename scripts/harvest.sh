#!/usr/bin/env bash
# Reads the part of a conversation not read before and saves Claude's suggestions for review.
# Usage: harvest.sh <session id> <transcript> <project root> <state dir>
set -uo pipefail
session=$1 transcript=$2 root=$3 state=$4
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
MAX_CHARS=200000

log() { echo "$(date '+%Y-%m-%d %H:%M') [${session:0:8}] $*"; }
setting() { git -C "$root" config --local "fieldnotes.$1" 2>/dev/null || echo "$2"; }

cd "$root" || exit 1
min_turns=$(setting minTurns 1)
model=$(setting model sonnet)
[[ "$min_turns" =~ ^[0-9]+$ ]] || min_turns=1

offset_file="$state/offsets/$session"
done_lines=$(cat "$offset_file" 2>/dev/null || echo 0)
total_lines=$(wc -l < "$transcript" | tr -d ' ')
(( total_lines > done_lines )) || exit 0

# Only what was said: no tool output, no subagents, no text the app added. Of a slash command,
# only what was typed after it. `entrypoint` says how the session was started: "sdk-..." is a
# script (`claude -p`, the Agent SDK). Without that mark, a message counts as typed by a person.
said=$(sed -n "$((done_lines + 1)),${total_lines}p" "$transcript" | jq -c '
    select((.type == "user" or .type == "assistant") and (.isMeta | not) and (.isSidechain | not))
    | {who: .type, script: ((.entrypoint // "") | startswith("sdk")), text: (.message.content
        | if type == "string" then . else (map(select(.type == "text") | .text) | join("\n")) end
        | gsub("<system-reminder>.*?</system-reminder>"; ""; "m")
        | if test("^\\s*<command-(name|message)>") then ((capture("<command-args>(?<a>.*?)</command-args>"; "m") | .a) // "") else . end)}
    | select(.text | test("\\S"))
    | select(.text | test("^\\s*(<(local-command|task-notification)|\\[Request interrupted)") | not)')

turns=$(jq -s 'map(select(.who == "user" and (.script | not))) | length' <<<"$said")
if (( turns < min_turns )); then
    log "skipped: $turns new messages typed by you (needs $min_turns)"
    exit 0
fi

excerpt=$(jq -rs --argjson max "$MAX_CHARS" 'map("### \(.who)\n\(.text)\n") | join("\n") | .[-$max:]' <<<"$said")
log "reading, $turns new messages from you"

# No shell, no network, no MCP, no editing: it reads the project and replies with suggestions.
# The transcript goes in on stdin, so no copy of it is written to disk.
if ! reply=$(FIELDNOTES_RUNNING=1 claude -p "$(cat "$here/keeper.md")

## Reply

You are running in the background on a finished conversation, given on stdin. Nobody can answer questions, and you can't edit files. Today is $(date +%F).

If nothing is worth keeping, reply with exactly \`NOTHING\`. Otherwise reply only with one block per fact:

- **<add | correct | remove>** in \`notes-<topic>\`: <the rule in one sentence>
  - Evidence: <file, or decided by the user with the date>
  - Replaces: <the old line, for correct and remove only>" \
    --model "$model" \
    --max-budget-usd 2 \
    --no-session-persistence \
    --strict-mcp-config \
    --setting-sources user \
    --permission-mode dontAsk \
    --tools "Read,Grep,Glob" \
    --disallowedTools "Read(**/.env*)" \
    <<<"$excerpt")
then
    log "failed: this part is read again if the conversation is resumed. $reply"
    exit 1
fi

if [[ ! "$reply" =~ [^[:space:]] ]]; then
    log "failed: empty reply"
    exit 1
elif [[ "$reply" =~ ^[[:space:]]*\`*NOTHING ]]; then
    log "nothing to keep"
else
    mkdir -p "$state/drafts"
    printf '%s\n' "$reply" > "$state/drafts/$(date +%Y%m%d-%H%M%S)-${session:0:8}.md"
    log "suggestions saved for review"
fi
echo "$total_lines" > "$offset_file"
