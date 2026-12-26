#!/usr/bin/env bash
# Runs one headless opencode task and prints exactly one OUTCOME line on stdout.
# Usage: run-opencode.sh <workdir> <model> <prompt-file>
set -uo pipefail

if [ "$#" -ne 3 ] || [ ! -d "$1" ] || [ ! -f "$3" ]; then
  echo "usage: run-opencode.sh <workdir> <model> <prompt-file>" >&2
  exit 2
fi
workdir=$1
model=$2
prompt_file=$3
bin=${OPENCODE_BIN:-opencode}
log_dir=${BACKROOM_LOG_DIR:-${TMPDIR:-/tmp}/backroom-logs}
mkdir -p "$log_dir"
log="$log_dir/run-$(date +%Y%m%d-%H%M%S)-$$.log"
echo "LOG: $log" >&2

# Skip the skills opencode would otherwise pick up from ~/.claude and ~/.agents
# (the owner's Claude Code skills, deleted ones in .trash included). The
# headless run keeps its own and the superpowers skills.
# stdin is closed: opencode waits for the end of an open pipe before it starts.
OPENCODE_DISABLE_CLAUDE_CODE_SKILLS=1 "$bin" run --dir "$workdir" -m "$model" --auto "$(cat "$prompt_file")" </dev/null >"$log" 2>&1
rc=$?

# A crashed run is a failure even if it printed DONE before dying.
if [ "$rc" -ne 0 ]; then
  echo "OUTCOME: FAILED opencode exited with status $rc"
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
