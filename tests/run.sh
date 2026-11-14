#!/usr/bin/env bash
# Runs every repo test. Touches nothing outside the repo and $TMPDIR.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
for t in tests/test_*.sh; do
  echo "== $t"
  bash "$t" || fail=1
done
if [ "$fail" -eq 0 ]; then echo "ALL PASSED"; else echo "FAILED"; exit 1; fi
