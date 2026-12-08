#!/usr/bin/env bash
# SessionEnd / PreCompact hook. Claude Code gives a plugin's SessionEnd hook about 1.5 seconds,
# so this only decides whether the project opted in, then hands over to harvest.sh in the background.
# It prints nothing: PreCompact output would become instructions for the summary.
set -uo pipefail

# The background run is a Claude session too: never take notes on the note keeper.
[[ -n "${FIELDNOTES_RUNNING:-}" ]] && exit 0
for tool in jq perl git claude; do command -v "$tool" >/dev/null || exit 0; done

input=$(cat)
{ read -r session; read -r transcript; read -r cwd; } < <(jq -r '.session_id // "", .transcript_path // "", .cwd // ""' <<<"$input")
[[ "$session" =~ ^[A-Za-z0-9_-]+$ && -f "$transcript" && -d "$cwd" ]] || exit 0

root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || exit 0
[[ "$(git -C "$root" config --local --type=bool fieldnotes.enabled 2>/dev/null)" == true ]] || exit 0

state="$(git -C "$root" rev-parse --path-format=absolute --git-common-dir)/fieldnotes"
mkdir -p "$state/offsets" || exit 0

# Leave the session's process group so closing the terminal doesn't kill the run, and hold a
# lock so two conversations ending together don't edit the same note. perl rather than
# setsid/flock because macOS has neither.
perl -MPOSIX=setsid -MFcntl=:flock -e '
    my ($lock, $log, @cmd) = @ARGV;
    exit 0 if fork;
    setsid();
    open STDIN, "<", "/dev/null";
    open STDOUT, ">>", $log;
    open STDERR, ">&", \*STDOUT;
    open my $l, ">>", $lock or exit 1;
    flock $l, LOCK_EX;
    system @cmd;
' "$state/lock" "$state/log" "$(dirname "${BASH_SOURCE[0]}")/harvest.sh" "$session" "$transcript" "$root" "$state"
exit 0
