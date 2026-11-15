#!/usr/bin/env bash
# Behaviour tests for bin/version.sh.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
repo=$(pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

check() { # check <name> <expected> <actual>
  if [ "$3" = "$2" ]; then
    echo "ok   $1"
  else
    echo "FAIL $1: expected '$2', got '$3'"; fail=1
  fi
}

# Exact bytes: "backroom 1.0.1" plus one newline (the trailing x keeps newlines).
out=$(bash bin/version.sh 2>"$tmp/err"; rc=$?; echo "x"; exit $rc)
rc=$?
check "prints the version with one newline" "backroom 1.0.1
x" "$out"
check "exits with status 0" "0" "$rc"
check "prints nothing on stderr" "" "$(cat "$tmp/err")"

out=$(cd "$tmp" && bash "$repo/bin/version.sh" 2>/dev/null; echo "rc=$?")
check "works from another directory" "backroom 1.0.1
rc=0" "$out"

out=$(bash bin/version.sh --help extra args 2>/dev/null; echo "rc=$?")
check "ignores arguments" "backroom 1.0.1
rc=0" "$out"

if [ -x bin/version.sh ]; then echo "ok   script is executable"; else echo "FAIL script is executable"; fail=1; fi

exit "$fail"
