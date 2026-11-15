#!/usr/bin/env bash
# Prints the first argument with ASCII letters in upper case.
set -uo pipefail
if [ -z "${1:-}" ]; then
  echo "usage: shout.sh <text>" >&2
  exit 2
fi
printf '%s\n' "$1" | LC_ALL=C tr 'a-z' 'A-Z'
