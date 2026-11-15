#!/usr/bin/env bash
# Behaviour tests for bin/shout.sh.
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

# Exact bytes: upper-cased text plus one newline (the trailing x keeps newlines).
out=$(bash bin/shout.sh "Hello, World 42" 2>"$tmp/err"; rc=$?; echo "x"; exit $rc)
rc=$?
check "upper-cases with one newline" "HELLO, WORLD 42
x" "$out"
check "exits with status 0" "0" "$rc"
check "prints nothing on stderr" "" "$(cat "$tmp/err")"

check "leaves upper case and symbols alone" "ABC-_!?" "$(bash bin/shout.sh "aBc-_!?")"
check "uses only the first argument" "HI" "$(bash bin/shout.sh hi extra args)"
check "treats --help as text" "--HELP" "$(bash bin/shout.sh --help)"
check "leaves non-ASCII letters alone" "CAFé" "$(bash bin/shout.sh "café")"

out=$(cd "$tmp" && bash "$repo/bin/shout.sh" hello 2>/dev/null; echo "rc=$?")
check "works from another directory" "HELLO
rc=0" "$out"

for args in none empty; do
  if [ "$args" = none ]; then
    out=$(bash bin/shout.sh 2>"$tmp/err"; echo "rc=$?")
  else
    out=$(bash bin/shout.sh "" 2>"$tmp/err"; echo "rc=$?")
  fi
  check "$args argument: no stdout, exit 2" "rc=2" "$out"
  check "$args argument: usage on stderr" "usage: shout.sh <text>" "$(cat "$tmp/err")"
done

if [ -x bin/shout.sh ]; then echo "ok   script is executable"; else echo "FAIL script is executable"; fail=1; fi

exit "$fail"
