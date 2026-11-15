#!/usr/bin/env bash
# Behaviour tests for bin/greet.sh.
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

# Exact bytes: "hello Alice" plus one newline (the trailing x keeps newlines).
out=$(bash bin/greet.sh Alice 2>"$tmp/err"; rc=$?; echo "x"; exit $rc)
rc=$?
check "greets with one newline" "hello Alice
x" "$out"
check "exits with status 0" "0" "$rc"
check "prints nothing on stderr" "" "$(cat "$tmp/err")"

check "keeps spaces and case" "hello Mary Ann" "$(bash bin/greet.sh "Mary Ann")"
check "uses only the first argument" "hello Bob" "$(bash bin/greet.sh Bob extra args)"
check "treats --help as a name" "hello --help" "$(bash bin/greet.sh --help)"

out=$(cd "$tmp" && bash "$repo/bin/greet.sh" Alice 2>/dev/null; echo "rc=$?")
check "works from another directory" "hello Alice
rc=0" "$out"

for args in none empty; do
  if [ "$args" = none ]; then
    out=$(bash bin/greet.sh 2>"$tmp/err"; echo "rc=$?")
  else
    out=$(bash bin/greet.sh "" 2>"$tmp/err"; echo "rc=$?")
  fi
  check "$args argument: no stdout, exit 2" "rc=2" "$out"
  check "$args argument: usage on stderr" "usage: greet.sh <name>" "$(cat "$tmp/err")"
done

if [ -x bin/greet.sh ]; then echo "ok   script is executable"; else echo "FAIL script is executable"; fail=1; fi

exit "$fail"
