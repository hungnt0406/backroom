#!/usr/bin/env bash
# Checks that the docs exist and that their relative links resolve.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

DOCS="README.md INSTALL.md CHANGELOG.md docs/setup.md docs/usage.md docs/architecture.md docs/troubleshooting.md docs/superpowers/README.md"

# missing_links <file>: prints each relative link in <file> whose target is missing.
missing_links() {
  local f=$1 dir l p
  dir=$(dirname "$f")
  set -f
  for l in $(grep -oE '\]\([^)]+\)' "$f" | sed -E 's/^\]\(//; s/\)$//; s/[[:space:]].*$//'); do
    case "$l" in http://*|https://*|mailto:*|'#'*) continue ;; esac
    p=${l%%#*}
    [ -e "$dir/$p" ] || echo "$l"
  done
  set +f
}

# The checker itself: a good link passes, a broken one is reported.
mkdir -p "$tmp/d" && : > "$tmp/d/there.md"
printf '[a](there.md) [b](there.md#x) [c](https://e.com) [d](#top) [e](gone.md)\n' > "$tmp/d/t.md"
got=$(missing_links "$tmp/d/t.md")
if [ "$got" = "gone.md" ]; then echo "ok   link checker finds only the broken link"; else echo "FAIL link checker: got '$got'"; fail=1; fi

for f in $DOCS; do
  if [ ! -f "$f" ]; then echo "FAIL $f exists"; fail=1; continue; fi
  echo "ok   $f exists"
  bad=$(missing_links "$f")
  if [ -z "$bad" ]; then echo "ok   $f links resolve"; else
    for b in $bad; do echo "FAIL $f links to missing $b"; done; fail=1; fi
done

for f in README.md docs/architecture.md; do
  if [ -f "$f" ] && grep -q '^```mermaid' "$f"; then echo "ok   $f has a mermaid diagram"; else echo "FAIL $f has a mermaid diagram"; fail=1; fi
done

# multi-project: the docs describe it.
mentions() { # mentions <file> <text>
  if grep -qF -- "$2" "$1"; then echo "ok   $1 mentions $2"; else echo "FAIL $1 mentions $2"; fail=1; fi
}
for f in README.md docs/setup.md; do
  mentions "$f" 'install.sh --project'
  mentions "$f" 'install.sh --migrate'
done
mentions docs/usage.md 'one bot per project'
mentions docs/architecture.md 'one gateway'
mentions docs/architecture.md 'max_in_progress_per_profile'
mentions docs/troubleshooting.md 'already used by'
mentions docs/troubleshooting.md 'run --migrate from a terminal'
mentions docs/troubleshooting.md '~/.hermes/profiles/pm-backroom/cache/scratch/backroom-restart.log'
mentions docs/setup.md 'Upgrading from 1.x'
mentions INSTALL.md 'install.sh --project'
mentions AGENTS.md 'owner-only'
if grep -qE '^## \[2\.0\]' CHANGELOG.md; then echo "ok   CHANGELOG.md has a 2.0 entry"; else echo "FAIL CHANGELOG.md has a 2.0 entry"; fail=1; fi
mentions README.md 'version-2.0'

exit "$fail"
