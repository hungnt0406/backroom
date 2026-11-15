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

exit "$fail"
