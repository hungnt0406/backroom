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
OPENCODE_DISABLE_CLAUDE_CODE_SKILLS=1 "$bin" run --dir "$workdir" -m "$model" --auto "$(cat "$prompt_file")" </dev/null >"$log" 2>&1 &
pid=$!

# Stops opencode and everything it started. The tree is listed first, because a
# child of a stopped process can no longer be found through it.
tree() { local c; echo "$1"; for c in $(pgrep -P "$1"); do tree "$c"; done; }
stop() {
  local pids n=0
  pids=$(tree "$pid")
  kill $pids 2>/dev/null
  while kill -0 $pids 2>/dev/null && [ "$n" -lt 5 ]; do sleep 1; n=$((n + 1)); done
  kill -9 $pids 2>/dev/null
}
trap 'stop; exit 143' HUP INT TERM

# opencode can go silent and never end, for example after a usage limit. Count
# the loops, not the clock: a laptop that slept is not a silent run. There is no
# limit on the whole run here: the board's runtime cap covers that.
idle_max=${BACKROOM_RUN_IDLE:-1800} # seconds with no new output
size=0 idle=0
while sleep 1; kill -0 "$pid" 2>/dev/null; do
  idle=$((idle + 1))
  now=$(wc -c <"$log")
  if [ "$now" -ne "$size" ]; then size=$now idle=0; fi
  if [ "$idle" -ge "$idle_max" ]; then
    stop
    wait "$pid" 2>/dev/null
    echo "OUTCOME: FAILED no output for $idle_max s"
    exit 0
  fi
done
wait "$pid" 2>/dev/null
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
