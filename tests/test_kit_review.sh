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

bash "$kr" "$tmp/work" test/model "$tmp/missing.txt" >/dev/null 2>&1
[ "$?" -eq 2 ] && ok "missing prompt file exits 2" || bad "missing prompt file exits 2"

exit "$fail"
