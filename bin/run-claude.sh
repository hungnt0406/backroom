#!/usr/bin/env bash
# Runs one headless Claude Code task and prints exactly one OUTCOME line on stdout.
# Usage: run-claude.sh <workdir> <model> <prompt-file>
# Reads claude-settings.json, claude-headless.md and superpowers-dir from its own
# folder, and Backroom's plugin from ../claude-plugin. install.sh puts them there.
set -uo pipefail

if [ "$#" -ne 3 ] || [ ! -d "$1" ] || [ ! -f "$3" ]; then
  echo "usage: run-claude.sh <workdir> <model> <prompt-file>" >&2
  exit 2
fi
workdir=$1
model=$2
prompt_file=$3
# Read the prompt now: a relative path means the caller's directory, and the run
# below changes into the workdir.
prompt=$(cat "$prompt_file") || { echo "run-claude.sh: cannot read $prompt_file" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
plugin=$(cd "$here/../claude-plugin" 2>/dev/null && pwd) || { echo "run-claude.sh: no $here/../claude-plugin" >&2; exit 2; }
superpowers=$(head -n 1 "$here/superpowers-dir" 2>/dev/null)
[ -n "$superpowers" ] || { echo "run-claude.sh: no $here/superpowers-dir" >&2; exit 2; }
bin=${CLAUDE_BIN:-claude}
log_dir=${BACKROOM_LOG_DIR:-${TMPDIR:-/tmp}/backroom-logs}
mkdir -p "$log_dir"
log="$log_dir/run-$(date +%Y%m%d-%H%M%S)-$$.log"
echo "LOG: $log" >&2

# The owner's own settings are left out (setting sources), and the run leaves no
# session behind. Limits come from Backroom's settings file, which still applies
# in bypass mode.
( cd "$workdir" && "$bin" -p \
    --model "$model" \
    --permission-mode bypassPermissions \
    --settings "$here/claude-settings.json" \
    --setting-sources "project,local" \
    --no-session-persistence \
    --append-system-prompt-file "$here/claude-headless.md" \
    --plugin-dir "$superpowers" \
    --plugin-dir "$plugin" \
    "$prompt" ) >"$log" 2>&1 </dev/null
rc=$?

# A crashed run is a failure even if it printed DONE before dying.
if [ "$rc" -ne 0 ]; then
  echo "OUTCOME: FAILED claude exited with status $rc"
  exit 0
fi

esc=$(printf '\033')
# A line still holding the prompt's "<reason>" placeholder is an echo of the
# instructions, not an outcome.
line=$(sed "s/${esc}\[[0-9;]*[a-zA-Z]//g" "$log" \
  | grep -E '^[[:space:]]*OUTCOME: (DONE[[:space:]]*$|DEVIATION .+|FAILED .+)' \
  | grep -vF '<reason>' \
  | tail -n 1 \
  | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')
echo "${line:-OUTCOME: FAILED no outcome line}"
