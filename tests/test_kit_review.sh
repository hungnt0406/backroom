#!/usr/bin/env bash
# Behaviour tests for claude-plugin/bin/backroom-kit-review, using a fake opencode.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
kr=claude-plugin/bin/backroom-kit-review
mkdir "$tmp/work"
echo "review the diff" > "$tmp/prompt.txt"

cat > "$tmp/fake-opencode" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$FAKE_ARGS"
pwd -P > "$FAKE_ARGS.cwd"
printf '%s\n' "${OPENCODE_DISABLE_CLAUDE_CODE_SKILLS:-unset}" > "$FAKE_ARGS.env"
printf '%b\n' "$FAKE_OUT"
exit "${FAKE_RC:-0}"
EOF
chmod +x "$tmp/fake-opencode"
export OPENCODE_BIN="$tmp/fake-opencode" BACKROOM_LOG_DIR="$tmp/logs" FAKE_ARGS="$tmp/args"

run() { FAKE_OUT="$1" FAKE_RC="${2:-0}" bash "$kr" "$tmp/work" test/model "$tmp/prompt.txt" 2>/dev/null; }
check() { # check <name> <expected last line> <fake output> [fake exit status]
  local out last n
  out=$(run "$3" "${4:-0}")
  last=$(printf '%s\n' "$out" | tail -n 1)
  n=$(printf '%s\n' "$out" | grep -c '^[[:space:]]*VERDICT:')
  if [ "$last" = "$2" ] && [ "$n" -eq 1 ]; then ok "$1"; else bad "$1: expected '$2' once, got '$last' ($n verdict lines)"; fi
}

check "pass" "VERDICT: PASS" "looks fine\nVERDICT: PASS"
check "blocking keeps its count" "VERDICT: BLOCKING 2" "two problems\nVERDICT: BLOCKING 2"
check "prompt echo is skipped" "VERDICT: PASS" "end with VERDICT: PASS or\nVERDICT: BLOCKING <n>\nVERDICT: PASS"
check "crash is a failure" "VERDICT: FAILED opencode exited with status 3" "VERDICT: PASS" 3
check "no verdict is a failure" "VERDICT: FAILED no verdict line" "I looked at it"
check "last verdict wins" "VERDICT: BLOCKING 1" "VERDICT: PASS\nVERDICT: BLOCKING 1"
check "colour codes are ignored" "VERDICT: PASS" "\033[32mVERDICT: PASS\033[0m"
check "blocking without a number is not a verdict" "VERDICT: FAILED no verdict line" "VERDICT: BLOCKING some"

out=$(run "## Findings\nnone\nVERDICT: PASS")
printf '%s\n' "$out" | grep -Fxq "## Findings" && ok "the report is printed" || bad "the report is printed: '$out'"

run "VERDICT: PASS" >/dev/null
expected=$(printf '%s\n' run -m test/model "review the diff")
[ "$(cat "$tmp/args")" = "$expected" ] && ok "passes the right arguments" || bad "passes the right arguments: got '$(cat "$tmp/args")'"
[ "$(cat "$tmp/args.cwd")" = "$(cd "$tmp/work" && pwd -P)" ] && ok "runs in the worktree" || bad "runs in the worktree: got '$(cat "$tmp/args.cwd")'"
[ "$(cat "$tmp/args.env")" = "1" ] && ok "skips the owner's Claude Code skills" || bad "skips the owner's Claude Code skills"

# A relative worktree, prompt and opencode, with a CDPATH that holds another "work".
mkdir -p "$tmp/other/work"
rel=$(cd "$tmp" && CDPATH="$tmp/other" OPENCODE_BIN=./fake-opencode FAKE_OUT="VERDICT: PASS" bash "$OLDPWD/$kr" work test/model prompt.txt 2>/dev/null)
[ "$rel" = "VERDICT: PASS" ] && ok "relative paths work" || bad "relative paths work: got '$rel'"
[ "$(cat "$tmp/args.cwd")" = "$(cd "$tmp/work" && pwd -P)" ] && ok "CDPATH does not change the worktree" || bad "CDPATH does not change the worktree: got '$(cat "$tmp/args.cwd")'"

log_line=$(FAKE_OUT="VERDICT: PASS" bash "$kr" "$tmp/work" test/model "$tmp/prompt.txt" 2>&1 >/dev/null)
log_path=${log_line#LOG: }
[ -f "$log_path" ] && grep -Fq "VERDICT: PASS" "$log_path" && ok "LOG: names the full log" || bad "LOG: names the full log: '$log_line'"

# An opencode that waits for the end of its stdin, as the real one does on a pipe.
cat > "$tmp/stdin-opencode" <<'EOS'
#!/usr/bin/env bash
cat >/dev/null
echo "VERDICT: PASS"
EOS
chmod +x "$tmp/stdin-opencode"
# stdin is a pipe held open on fd 9. Closing it ends a run that hung.
mkfifo "$tmp/open-stdin"
exec 9<>"$tmp/open-stdin"
OPENCODE_BIN="$tmp/stdin-opencode" bash "$kr" "$tmp/work" test/model "$tmp/prompt.txt" \
  <"$tmp/open-stdin" >"$tmp/stdin.out" 2>/dev/null 9>&- &
pid=$!
tries=0
while kill -0 "$pid" 2>/dev/null && [ "$tries" -lt 50 ]; do sleep 0.1; tries=$((tries + 1)); done
if kill -0 "$pid" 2>/dev/null; then hung=1; else hung=0; fi
exec 9>&-
wait "$pid"
[ "$hung" -eq 0 ] && [ "$(cat "$tmp/stdin.out")" = "VERDICT: PASS" ] && ok "an open stdin does not hang the review" || bad "an open stdin does not hang the review: hung=$hung, got '$(cat "$tmp/stdin.out")'"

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
  late) for i in 1 2 3 4 5; do echo "step $i"; sleep 1; done; kill "$!"; echo "VERDICT: PASS" ;;
  *) while :; do sleep 1; done ;;
esac
EOS
chmod +x "$tmp/slow-opencode"
export SLOW_PIDS="$tmp/slow.pids"
gone() { # the fake opencode and its child are both dead
  local p
  for p in $(cat "$SLOW_PIDS"); do if kill -0 "$p" 2>/dev/null; then return 1; fi; done
}
slow() { # slow <name> <kind> <idle limit> <total limit> <expected last line> [line for opencode's own log]
  local last
  last=$(SLOW=$2 SLOW_LOG="${6:-}" OPENCODE_BIN="$tmp/slow-opencode" BACKROOM_REVIEW_IDLE=$3 BACKROOM_REVIEW_MAX=$4 \
    bash "$kr" "$tmp/work" test/model "$tmp/prompt.txt" 2>/dev/null | tail -n 1)
  if [ "$last" = "$5" ] && gone; then ok "$1"; else bad "$1: expected '$5' and no process left, got '$last'"; fi
}
limit='level=ERROR providerID=test modelID=model small=false error="usage_limit_reached"'
export OPENCODE_LOG="$tmp/opencode.log"
slow "a silent review is stopped, with no opencode log" silent 3 60 "VERDICT: FAILED no output for 3 s"
echo "$limit" > "$OPENCODE_LOG"
slow "a usage limit from an earlier run is not named" silent 3 60 "VERDICT: FAILED no output for 3 s"
slow "a usage limit in this run is named" silent 3 60 "VERDICT: FAILED no output for 3 s, after a usage limit" "$limit"
slow "another model's usage limit is not named" silent 3 60 "VERDICT: FAILED no output for 3 s" "${limit/modelID=model/modelID=other}"
slow "an opencode that ignores TERM is stopped" stubborn 2 60 "VERDICT: FAILED no output for 2 s"
slow "a review that never ends is stopped" chatty 60 4 "VERDICT: FAILED still running after 4 s"
slow "a slow review that keeps printing finishes" late 4 60 "VERDICT: PASS"

rm -f "$SLOW_PIDS"
SLOW=silent OPENCODE_BIN="$tmp/slow-opencode" bash "$kr" "$tmp/work" test/model "$tmp/prompt.txt" >/dev/null 2>&1 &
pid=$!
tries=0
while [ ! -s "$SLOW_PIDS" ] && [ "$tries" -lt 50 ]; do sleep 0.1; tries=$((tries + 1)); done
kill "$pid"
wait "$pid" 2>/dev/null
[ -s "$SLOW_PIDS" ] && gone && ok "stopping the script stops opencode" || bad "stopping the script stops opencode"

bash "$kr" "$tmp/work" test/model "$tmp/missing.txt" >/dev/null 2>&1
[ "$?" -eq 2 ] && ok "missing prompt file exits 2" || bad "missing prompt file exits 2"

exit "$fail"
