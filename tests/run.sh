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
printf '%s\n' "$@" > "$FAKE_OUT/args"; cat > "$FAKE_OUT/stdin"; echo run >> "$FAKE_OUT/runs"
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

git -C "$project" config fieldnotes.enabled true
fire; check "short conversation skipped" '[[ ! -e "$tmp/runs" ]] && grep -q "skipped: 2" "$state/log"'

user "three <system-reminder>HIDDEN
LINES</system-reminder>"; user "<command-name>/clear</command-name>"; user "four"
jq -nc '{type:"user",isMeta:true,message:{content:"METATEXT"}}' >> "$t"
echo 1 > "$tmp/exit"
fire; check "failed run is not marked as read" '[[ $(runs) == 1 && ! -e "$state/offsets/s1" ]] && grep -q "failed" "$state/log"'
echo 0 > "$tmp/exit"
fire; check "a failed part is read again" '[[ $(runs) == 2 && -s "$state/offsets/s1" ]]'
check "only what was said is sent" 'grep -q four "$tmp/stdin" && grep -q answer "$tmp/stdin" && ! grep -qE "HIDDEN|LINES|METATEXT|TOOLDUMP|command-name" "$tmp/stdin"'
check "no shell tool is given" 'grep -qx "Read,Grep,Glob,Edit,Write" "$tmp/args"'
check "the hook prints nothing" '[[ ! -s "$tmp/hook-out" ]]'
fire; check "nothing new, no run" '[[ $(runs) == 2 ]]'
for i in 5 6 7 8; do user "later $i"; done
FIELDNOTES_RUNNING=1 fire; check "never reads its own runs" '[[ $(runs) == 2 ]]'
fire; check "only the new part is read" '[[ $(runs) == 3 ]] && grep -q "later 8" "$tmp/stdin" && ! grep -q four "$tmp/stdin"'
git -C "$project" config fieldnotes.enabled false
for i in 1 2 3 4; do user "x $i"; done
fire; check "off means off" '[[ $(runs) == 3 ]]'

start() { jq -nc --arg c "$project" '{cwd:$c,hook_event_name:"SessionStart"}' | "$repo/scripts/list-notes.sh"; }
check "no notes, nothing shown" '[[ -z "$(start)" ]]'
mkdir "$project/fieldnotes"; printf -- '---\ndescription: Bookings: limits\n---\n\nBODYTEXT\n' > "$project/fieldnotes/bookings.md"
check "a new session sees descriptions only" 'start | grep -q "fieldnotes/bookings.md: Bookings: limits" && ! start | grep -q BODYTEXT'
check "it may edit only fieldnotes/" 'grep -qx "Edit(/fieldnotes/\*\*)" "$tmp/args"'

(( fails == 0 )) && echo "all passed" || { echo "$fails failed"; cat "$state/log"; exit 1; }
