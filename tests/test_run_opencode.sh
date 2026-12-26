#!/usr/bin/env bash
# Behaviour tests for bin/run-opencode.sh, using a fake opencode.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/work"
echo "do the task" > "$tmp/prompt.txt"

cat > "$tmp/fake-opencode" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$FAKE_ARGS"
printf '%s\n' "${OPENCODE_DISABLE_CLAUDE_CODE_SKILLS:-unset}" > "$FAKE_ARGS.env"
printf '%b\n' "$FAKE_OUT"
exit "${FAKE_RC:-0}"
EOF
chmod +x "$tmp/fake-opencode"
export OPENCODE_BIN="$tmp/fake-opencode" BACKROOM_LOG_DIR="$tmp/logs" FAKE_ARGS="$tmp/args"

check() { # check <name> <expected stdout> <fake output> [fake exit status]
  local got
  got=$(FAKE_OUT="$3" FAKE_RC="${4:-0}" bash bin/run-opencode.sh "$tmp/work" test/model "$tmp/prompt.txt" 2>/dev/null)
  if [ "$got" = "$2" ]; then
    echo "ok   $1"
  else
    echo "FAIL $1: expected '$2', got '$got'"; fail=1
  fi
}

check "done passes through" "OUTCOME: DONE" "working...\nOUTCOME: DONE"
check "deviation keeps its reason" "OUTCOME: DEVIATION needs a new dependency" "OUTCOME: DEVIATION needs a new dependency"
check "missing line is a failure" "OUTCOME: FAILED no outcome line" "all finished, I think"
check "nonzero exit is a failure" "OUTCOME: FAILED opencode exited with status 3" "OUTCOME: DONE" 3
check "last outcome line wins" "OUTCOME: FAILED tests red" "OUTCOME: DONE\nOUTCOME: FAILED tests red"
check "colour codes are ignored" "OUTCOME: DONE" "\033[32mOUTCOME: DONE\033[0m"
check "indented line is accepted" "OUTCOME: DONE" "  OUTCOME: DONE  "
check "done with trailing words is rejected" "OUTCOME: FAILED no outcome line" "OUTCOME: DONE probably"
check "echoed prompt template is not an outcome" "OUTCOME: FAILED no outcome line" "OUTCOME: DEVIATION <reason> or OUTCOME: FAILED <reason>.\nstopped early"
check "template echo after a real line is ignored" "OUTCOME: DONE" "OUTCOME: DONE\n   OUTCOME: FAILED <reason>"

FAKE_OUT="OUTCOME: DONE" bash bin/run-opencode.sh "$tmp/work" test/model "$tmp/prompt.txt" >/dev/null 2>&1
expected=$(printf '%s\n' run --dir "$tmp/work" -m test/model --auto "do the task")
if [ "$(cat "$tmp/args")" = "$expected" ]; then
  echo "ok   passes the right arguments"
else
  echo "FAIL passes the right arguments: got '$(cat "$tmp/args")'"; fail=1
fi

if [ "$(cat "$tmp/args.env")" = "1" ]; then
  echo "ok   skips the owner's Claude Code skills"
else
  echo "FAIL skips the owner's Claude Code skills: got '$(cat "$tmp/args.env")'"; fail=1
fi

bash bin/run-opencode.sh "$tmp/work" test/model "$tmp/missing.txt" >/dev/null 2>&1
if [ "$?" -eq 2 ]; then
  echo "ok   missing prompt file exits 2"
else
  echo "FAIL missing prompt file exits 2"; fail=1
fi

log_line=$(FAKE_OUT="OUTCOME: DONE" bash bin/run-opencode.sh "$tmp/work" test/model "$tmp/prompt.txt" 2>&1 >/dev/null)
log_path=${log_line#LOG: }
if [ -f "$log_path" ] && grep -qF "OUTCOME: DONE" "$log_path"; then
  echo "ok   full output is kept in the log"
else
  echo "FAIL full output is kept in the log: '$log_line'"; fail=1
fi

# An opencode that waits for the end of its stdin, as the real one does on a pipe.
cat > "$tmp/stdin-opencode" <<'EOS'
#!/usr/bin/env bash
cat >/dev/null
echo "OUTCOME: DONE"
EOS
chmod +x "$tmp/stdin-opencode"
# stdin is a pipe held open on fd 9. Closing it ends a run that hung.
mkfifo "$tmp/open-stdin"
exec 9<>"$tmp/open-stdin"
OPENCODE_BIN="$tmp/stdin-opencode" bash bin/run-opencode.sh "$tmp/work" test/model "$tmp/prompt.txt" \
  <"$tmp/open-stdin" >"$tmp/stdin.out" 2>/dev/null 9>&- &
pid=$!
tries=0
while kill -0 "$pid" 2>/dev/null && [ "$tries" -lt 50 ]; do sleep 0.1; tries=$((tries + 1)); done
if kill -0 "$pid" 2>/dev/null; then hung=1; else hung=0; fi
exec 9>&-
wait "$pid"
if [ "$hung" -eq 0 ] && [ "$(cat "$tmp/stdin.out")" = "OUTCOME: DONE" ]; then
  echo "ok   an open stdin does not hang the run"
else
  echo "FAIL an open stdin does not hang the run: hung=$hung, got '$(cat "$tmp/stdin.out")'"; fail=1
fi

# An opencode that starts a child, then goes silent, prints for ever, or finishes late.
cat > "$tmp/slow-opencode" <<'EOS'
#!/usr/bin/env bash
[ "$SLOW" = stubborn ] && trap '' TERM
sleep 300 &
echo "$! $$" > "$SLOW_PIDS"
echo "started"
[ -n "${SLOW_LOG:-}" ] && echo "$SLOW_LOG" >> "$OPENCODE_LOG"
case "$SLOW" in
  chatty) while :; do echo working; sleep 1; done ;;
  late) for i in 1 2 3 4 5; do echo "step $i"; sleep 1; done; kill "$!"; echo "OUTCOME: DONE" ;;
  *) while :; do sleep 1; done ;;
esac
EOS
chmod +x "$tmp/slow-opencode"
export SLOW_PIDS="$tmp/slow.pids"
gone() { # the fake opencode and its child are both dead
  local p
  for p in $(cat "$SLOW_PIDS"); do if kill -0 "$p" 2>/dev/null; then return 1; fi; done
}
slow() { # slow <name> <kind> <idle limit> <expected stdout>
  local got
  got=$(SLOW=$2 OPENCODE_BIN="$tmp/slow-opencode" BACKROOM_RUN_IDLE=$3 \
    bash bin/run-opencode.sh "$tmp/work" test/model "$tmp/prompt.txt" 2>/dev/null)
  if [ "$got" = "$4" ] && gone; then
    echo "ok   $1"
  else
    echo "FAIL $1: expected '$4' and no process left, got '$got'"; fail=1
  fi
}
slow "a silent run is stopped" silent 3 "OUTCOME: FAILED no output for 3 s"
slow "an opencode that ignores TERM is stopped" stubborn 2 "OUTCOME: FAILED no output for 2 s"
slow "a slow run that keeps printing finishes" late 4 "OUTCOME: DONE"

exit "$fail"
