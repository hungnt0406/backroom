#!/usr/bin/env bash
# Checks that the docs exist and that their relative links resolve.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

DOCS="README.md INSTALL.md CHANGELOG.md docs/setup.md docs/usage.md docs/architecture.md docs/troubleshooting.md docs/images/README.md"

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

mentions() { # mentions <file> <text>
  if grep -qF -- "$2" "$1"; then echo "ok   $1 mentions $2"; else echo "FAIL $1 mentions $2"; fail=1; fi
}

# Diagrams are draw.io: a .drawio source and an SVG export with the diagram embedded.
# check_diagram <page> <name> <link as written in the page>
check_diagram() {
  local page=$1 name=$2 link=$3 src="docs/images/$2.drawio" svg="docs/images/$2.drawio.svg"
  if grep -q '^```mermaid' "$page"; then echo "FAIL $page has no mermaid block"; fail=1; else echo "ok   $page has no mermaid block"; fi
  if grep -qF -- "]($link)" "$page"; then echo "ok   $page shows $link"; else echo "FAIL $page shows $link"; fail=1; fi
  if [ -s "$src" ] && grep -q '<mxfile' "$src"; then echo "ok   $src is a draw.io file"; else echo "FAIL $src is a draw.io file"; fail=1; fi
  if [ -s "$svg" ] && grep -q '<svg' "$svg"; then echo "ok   $svg is an svg"; else echo "FAIL $svg is an svg"; fail=1; fi
  if [ -s "$svg" ] && grep -qE 'content="[^"]*mxfile' "$svg"; then echo "ok   $svg embeds its diagram"; else echo "FAIL $svg embeds its diagram"; fail=1; fi
}
check_diagram README.md how-it-works docs/images/how-it-works.drawio.svg
check_diagram docs/architecture.md task-lifecycle images/task-lifecycle.drawio.svg
check_diagram docs/architecture.md two-harnesses images/two-harnesses.drawio.svg
mentions docs/images/README.md 'drawio -x -f svg -e -b 10'

# multi-project: the docs describe it.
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

# claude-code-support: the docs describe the targets and the Claude Code session.
mentions docs/setup.md '--target hermes|claude|both'
mentions docs/setup.md 'backroom/targets'
mentions docs/usage.md 'claude-code/'
mentions docs/usage.md '/backroom:ship'
mentions docs/usage.md '/backroom:tend'
mentions docs/usage.md '--merge'
mentions README.md '/backroom:tend'
mentions CHANGELOG.md '/backroom:tend'
mentions docs/setup.md 'install.sh --global'
mentions docs/setup.md 'claude-global'
mentions INSTALL.md 'install.sh --global'
mentions README.md 'install.sh --global'
mentions CHANGELOG.md '/backroom:pm'
# remove-claude-pm: no guide sends the owner to the removed PM session or guard.
for f in README.md INSTALL.md docs/usage.md docs/architecture.md docs/setup.md docs/troubleshooting.md; do
  if grep -Eq '/backroom:pm|backroom-claude (<repo>|--open-pr)|backroom-project|[Pp]ush guard' "$f"; then
    echo "FAIL $f describes the removed Claude Code PM"; fail=1; else echo "ok   $f does not describe the removed Claude Code PM"; fi
done
mentions docs/architecture.md 'run-claude.sh'
mentions README.md 'Claude Code'
mentions INSTALL.md '--target'
mentions CHANGELOG.md 'claude-code/'

# kit-flow: the docs describe /backroom:flow.
mentions README.md '/backroom:flow'
mentions CHANGELOG.md '/backroom:flow [<slug>] [--ship [--merge]]'
mentions docs/usage.md '/backroom:flow [<slug>] [--ship [--merge]]'
mentions docs/usage.md '/backroom:ship <slug> [--merge]'
mentions docs/usage.md 'at most 5 rounds'
mentions docs/usage.md 'Waiting for the owner'

# Every draw.io image a spec shows (a line that starts with ![) exists, has its source next to it, and embeds its diagram.
for f in docs/tasks/*/spec.md; do
  for l in $(grep -oE '^!\[[^]]*\]\(images/[^) ]+\.drawio\.svg\)' "$f" | sed -E 's/^.*\]\(//; s/\)$//'); do
    svg="$(dirname "$f")/$l"; src="${svg%.svg}"
    if [ -s "$src" ] && grep -q '<mxfile' "$src"; then echo "ok   $src is a draw.io file"; else echo "FAIL $src is a draw.io file"; fail=1; fi
    if [ -s "$svg" ] && grep -qE 'content="[^"]*mxfile' "$svg"; then echo "ok   $svg embeds its diagram"; else echo "FAIL $svg embeds its diagram"; fail=1; fi
  done
done

exit "$fail"
