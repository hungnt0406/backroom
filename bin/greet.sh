#!/usr/bin/env bash
# Prints "hello NAME" for the first argument.
set -uo pipefail
if [ -z "${1:-}" ]; then
  echo "usage: greet.sh <name>" >&2
  exit 2
fi
printf 'hello %s\n' "$1"
