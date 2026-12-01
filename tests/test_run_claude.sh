#!/usr/bin/env bash
# Behaviour tests for bin/run-claude.sh, using a fake claude.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/work" "$tmp/prof/bin" "$tmp/prof/claude-plugin" "$tmp/sp"
cp bin/run-claude.sh "$tmp/prof/bin/run-claude.sh"
echo '{}' > "$tmp/prof/bin/claude-settings.json"
echo 'headless rules' > "$tmp/prof/bin/claude-headless.md"
printf '%s\n' "$tmp/sp" > "$tmp/prof/bin/superpowers-dir"
echo "do the task" > "$tmp/prompt.txt"

cat > "$tmp/fake-claude" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$FAKE_ARGS"
pwd > "$FAKE_ARGS.cwd"
printf '%b\n' "$FAKE_OUT"
exit "${FAKE_RC:-0}"
EOF
chmod +x "$tmp/fake-claude"
export CLAUDE_BIN="$tmp/fake-claude" BACKROOM_LOG_DIR="$tmp/logs" FAKE_ARGS="$tmp/args"
run() { bash "$tmp/prof/bin/run-claude.sh" "$tmp/work" opus "$tmp/prompt.txt"; }

check() { # check <name> <expected stdout> <fake output> [fake exit status]
  local got
  got=$(FAKE_OUT="$3" FAKE_RC="${4:-0}" run 2>/dev/null)
  if [ "$got" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1: expected '$2', got '$got'"; fail=1; fi
}
check "done passes through" "OUTCOME: DONE" "working...\nOUTCOME: DONE"
check "deviation keeps its reason" "OUTCOME: DEVIATION needs a new dependency" "OUTCOME: DEVIATION needs a new dependency"
check "missing line is a failure" "OUTCOME: FAILED no outcome line" "all finished, I think"
check "nonzero exit is a failure" "OUTCOME: FAILED claude exited with status 3" "OUTCOME: DONE" 3
check "last outcome line wins" "OUTCOME: FAILED tests red" "OUTCOME: DONE\nOUTCOME: FAILED tests red"
check "colour codes are ignored" "OUTCOME: DONE" "\033[32mOUTCOME: DONE\033[0m"
check "indented line is accepted" "OUTCOME: DONE" "  OUTCOME: DONE  "
check "done with trailing words is rejected" "OUTCOME: FAILED no outcome line" "OUTCOME: DONE probably"
check "echoed prompt template is not an outcome" "OUTCOME: FAILED no outcome line" "OUTCOME: DEVIATION <reason> or OUTCOME: FAILED <reason>.\nstopped early"

FAKE_OUT="OUTCOME: DONE" run >/dev/null 2>"$tmp/err"
args=$(cat "$tmp/args")
has_arg() { if printf '%s\n' "$args" | grep -Fxq -- "$1"; then echo "ok   passes $1"; else echo "FAIL passes $1"; fail=1; fi; }
pair() { # pair <flag> <value>: the flag is directly followed by the value
  if printf '%s\n' "$args" | grep -A1 -Fx -- "$1" | tail -n 1 | grep -Fxq -- "$2"; then echo "ok   $1 $2"; else echo "FAIL $1 $2"; fail=1; fi
}
has_arg -p
has_arg --no-session-persistence
pair --model opus
pair --permission-mode bypassPermissions
pair --settings "$tmp/prof/bin/claude-settings.json"
pair --append-system-prompt-file "$tmp/prof/bin/claude-headless.md"
pair --setting-sources "project,local"
if printf '%s\n' "$args" | grep -Fxq -- "$tmp/sp" && printf '%s\n' "$args" | grep -Fxq -- "$(cd "$tmp/prof/claude-plugin" && pwd)"; then
  echo "ok   loads the superpowers and Backroom plugins"; else echo "FAIL loads the superpowers and Backroom plugins"; fail=1; fi
if printf '%s\n' "$args" | grep -Fxq 'do the task'; then echo "ok   passes the prompt"; else echo "FAIL passes the prompt"; fail=1; fi
if [ "$(cat "$tmp/args.cwd")" = "$(cd "$tmp/work" && pwd)" ]; then echo "ok   runs in the workdir"; else echo "FAIL runs in the workdir"; fail=1; fi
if printf '%s\n' "$args" | grep -Eq -- '^--(bare|dangerously-skip-permissions)$'; then echo "FAIL no --bare or skip-permissions"; fail=1; else echo "ok   no --bare or skip-permissions"; fi
if grep -q '^LOG: ' "$tmp/err"; then echo "ok   prints LOG on stderr"; else echo "FAIL prints LOG on stderr"; fail=1; fi
# A prompt file given relative to the caller's directory is read from there, not
# from the workdir, even when the workdir holds a file of the same name.
echo "the wrong prompt" > "$tmp/work/prompt.txt"
(cd "$tmp" && FAKE_OUT="OUTCOME: DONE" bash "$tmp/prof/bin/run-claude.sh" "$tmp/work" opus prompt.txt) >/dev/null 2>&1
if [ "$(tail -n 1 "$tmp/args")" = "do the task" ]; then echo "ok   relative prompt file is read from the caller's directory"; else echo "FAIL relative prompt file is read from the caller's directory: got '$(tail -n 1 "$tmp/args")'"; fail=1; fi
rm -f "$tmp/work/prompt.txt"
if bash "$tmp/prof/bin/run-claude.sh" "$tmp/nope" opus "$tmp/prompt.txt" >/dev/null 2>&1; then echo "FAIL usage error exits non-zero"; fail=1; else echo "ok   usage error exits non-zero"; fi
exit "$fail"
