#!/usr/bin/env bash
# Runs the hook against a throwaway project with a fake `claude`, so it costs nothing.
set -uo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fails=0
check() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; fails=$((fails + 1)); fi; }

mkdir -p "$tmp/bin" "$tmp/my project"
cat > "$tmp/bin/claude" <<'F'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$FAKE_OUT/args"; cat > "$FAKE_OUT/stdin"; echo run >> "$FAKE_OUT/runs"; cat "$FAKE_OUT/reply" 2>/dev/null || echo NOTHING
exit "$(cat "$FAKE_OUT/exit" 2>/dev/null || echo 0)"
F
chmod +x "$tmp/bin/claude"
export FAKE_OUT="$tmp" PATH="$tmp/bin:$PATH"
project="$tmp/my project"; git -C "$project" init -q
state="$project/.git/fieldnotes"
t="$tmp/t.jsonl"
user() { jq -nc --arg t "$1" '{type:"user",message:{content:$t}}' >> "$t"; }
bot() { jq -nc --arg t "$1" '{type:"assistant",message:{content:[{type:"text",text:$t},{type:"tool_use",input:"TOOLDUMP"}]}}' >> "$t"; }
fire() {
    jq -nc --arg t "$t" --arg c "$project" '{session_id:"s1",transcript_path:$t,cwd:$c,hook_event_name:"SessionEnd"}' | "$repo/scripts/on-session.sh" > "$tmp/hook-out"
    sleep 1
}
runs() { wc -l < "$tmp/runs" 2>/dev/null | tr -d ' ' || true; }

user "one"; bot "answer"; user "two"
fire; check "off by default" '[[ ! -e "$tmp/runs" && ! -e "$state" ]]'

git -C "$project" config fieldnotes.enabled true; git -C "$project" config fieldnotes.minTurns 4
fire; check "minTurns is respected" '[[ ! -e "$tmp/runs" ]] && grep -q "skipped: 2" "$state/log"'

user "three <system-reminder>HIDDEN
LINES</system-reminder>"; user "<command-name>/clear</command-name>"; user "four"
jq -nc '{type:"user",isMeta:true,message:{content:"METATEXT"}}' >> "$t"
echo 1 > "$tmp/exit"
fire; check "failed run is not marked as read" '[[ $(runs) == 1 && ! -e "$state/offsets/s1" ]] && grep -q "failed" "$state/log"'
echo 0 > "$tmp/exit"
fire; check "a failed part is read again" '[[ $(runs) == 2 && -s "$state/offsets/s1" ]]'
check "only what was said is sent" 'grep -q four "$tmp/stdin" && grep -q answer "$tmp/stdin" && ! grep -qE "HIDDEN|LINES|METATEXT|TOOLDUMP|command-name" "$tmp/stdin"'
check "it can only read" 'grep -qx "Read,Grep,Glob" "$tmp/args" && ! grep -qE "Edit|Write|Bash" "$tmp/args"'
check "the hook prints nothing" '[[ ! -s "$tmp/hook-out" ]]'
fire; check "nothing new, no run" '[[ $(runs) == 2 ]]'
for i in 5 6 7 8; do user "later $i"; done
FIELDNOTES_RUNNING=1 fire; check "never reads its own runs" '[[ $(runs) == 2 ]]'
fire; check "only the new part is read" '[[ $(runs) == 3 ]] && grep -q "later 8" "$tmp/stdin" && ! grep -q four "$tmp/stdin"'
git -C "$project" config fieldnotes.enabled false
for i in 1 2 3 4; do user "x $i"; done
fire; check "off means off" '[[ $(runs) == 3 ]]'

start() { jq -nc --arg c "$project" '{cwd:$c,hook_event_name:"SessionStart"}' | "$repo/scripts/pending.sh"; }
check "nothing to keep leaves no draft" '[[ ! -e "$state/drafts" && -z "$(start)" ]]'
git -C "$project" config fieldnotes.enabled true
echo "- **add** in notes-bookings: a rule" > "$tmp/reply"
fire; check "suggestions are saved for review" 'grep -q "a rule" "$state"/drafts/*.md'
check "a new session says so" 'start | jq -e ".systemMessage | test(\"1 conversation\")" >/dev/null'
check "the project itself is untouched" '[[ -z "$(git -C "$project" status --short)" ]]'

git -C "$project" config --unset fieldnotes.minTurns
n=$(runs)
jq -nc '{type:"user",entrypoint:"sdk-cli",message:{content:"scripted job"}}' >> "$t"
fire; check "a script's session is skipped" '[[ $(runs) == "$n" ]]'
user "<command-name>/clear</command-name><command-args></command-args>"; user "[Request interrupted by user]"
fire; check "a bare command is not a message" '[[ $(runs) == "$n" ]]'
jq -nc '{type:"user",entrypoint:"cli",message:{content:"just one"}}' >> "$t"
fire; check "one typed message is enough" '[[ $(runs) == $((n + 1)) ]] && grep -q "just one" "$tmp/stdin"'
user "<command-message>fix</command-message><command-name>/fix</command-name><command-args>cancelled
still counts</command-args>"
fire; check "text typed after a command counts" '[[ $(runs) == $((n + 2)) ]] && grep -q "still counts" "$tmp/stdin" && ! grep -q "command-" "$tmp/stdin"'

(( fails == 0 )) && echo "all passed" || { echo "$fails failed"; cat "$state/log"; exit 1; }
