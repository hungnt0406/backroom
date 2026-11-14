#!/usr/bin/env bash
# Static checks: each required file exists and contains each required rule.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
has() { # has <file> <fixed string>
  if [ -f "$1" ] && grep -qF -- "$2" "$1"; then
    echo "ok   $1: $2"
  else
    echo "FAIL $1: missing '$2'"; fail=1
  fi
}

# Task 1
has .gitignore '.worktrees/'
has AGENTS.md 'bash tests/run.sh'
has AGENTS.md 'never commit to `main`'
has AGENTS.md 'never push'
has AGENTS.md 'Why this needs review'
has templates/spec-template.md 'NEEDS CLARIFICATION'
has templates/spec-template.md '**Given**'
has templates/spec-template.md 'Independent test'
has templates/spec-template.md 'Out of scope'

exit "$fail"
