#!/usr/bin/env bash
# Behaviour tests for claude-plugin/bin/backroom-kit-models.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
km=claude-plugin/bin/backroom-kit-models

mkdir "$tmp/r" "$tmp/empty" "$tmp/crlf"
cat > "$tmp/r/AGENTS.md" <<'EOF'
# Project

## Tests

review-spec: wrong/from-tests

## Models

- build: opus
review-spec: cliproxy/gpt-6.1-sol   
- review-plan: cliproxy/gpt-6.2-sol

## Records

- review-standards: wrong/from-records
EOF
printf '## Models\r\n- build: sonnet  \r\n' > "$tmp/crlf/AGENTS.md"

check() { # check <name> <expected stdout> <repo> <role>
  local got
  got=$(bash "$km" "$3" "$4" 2>/dev/null)
  if [ "$got" = "$2" ]; then ok "$1"; else bad "$1: expected '$2', got '$got'"; fi
}

check "build with a leading dash" opus "$tmp/r" build
check "review-spec without a dash, trailing spaces trimmed" cliproxy/gpt-6.1-sol "$tmp/r" review-spec
check "review-plan is a role" cliproxy/gpt-6.2-sol "$tmp/r" review-plan
check "a line under another section is ignored" inherit "$tmp/r" review-standards
check "missing role line is inherit" inherit "$tmp/r" review-break-it
check "no AGENTS.md is inherit" inherit "$tmp/empty" build
check "CRLF and trailing spaces are trimmed" sonnet "$tmp/crlf" build

err=$(bash "$km" "$tmp/r" review-break-it 2>&1 >/dev/null)
case "$err" in *"using inherit"*) ok "stderr notes the fallback" ;; *) bad "stderr notes the fallback: '$err'" ;; esac
err=$(bash "$km" "$tmp/r" build 2>&1 >/dev/null)
[ -z "$err" ] && ok "no note when the line is found" || bad "no note when the line is found: '$err'"

bash "$km" "$tmp/r" nope >/dev/null 2>&1
[ "$?" -eq 2 ] && ok "bad role exits 2" || bad "bad role exits 2"
bash "$km" "$tmp/r" >/dev/null 2>&1
[ "$?" -eq 2 ] && ok "missing argument exits 2" || bad "missing argument exits 2"

exit "$fail"
