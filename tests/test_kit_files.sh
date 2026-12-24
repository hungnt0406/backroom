#!/usr/bin/env bash
# Checks the /backroom kit commands, skills and subagents in claude-plugin/.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
cp=claude-plugin

front() { sed -n '1{/^---$/!q;};1d;/^---$/q;p' "$1"; } # front <file>: its YAML frontmatter lines
fm() { front "$1" | sed -n "s/^$2:[[:space:]]*//p" | head -n 1; } # fm <file> <key>

kit_files=
for c in init design plan build review e2e ship; do
  f=$cp/commands/$c.md; kit_files="$kit_files $f"
  if [ -f "$f" ] && [ "$(head -n 1 "$f")" = "---" ] && [ -n "$(fm "$f" description)" ]; then
    ok "command $c has a description"; else bad "command $c has a description"; fi
done
for s in backroom-kit-design backroom-kit-plan backroom-kit-review backroom-kit-deslop e2e-creation; do
  f=$cp/skills/$s/SKILL.md; kit_files="$kit_files $f"
  if [ -f "$f" ] && [ "$(fm "$f" name)" = "$s" ] && [ -n "$(fm "$f" description)" ]; then
    ok "skill $s is named and described"; else bad "skill $s is named and described"; fi
done
for a in backroom-kit-builder backroom-kit-reviewer; do
  f=$cp/agents/$a.md; kit_files="$kit_files $f"
  if [ -f "$f" ] && [ "$(fm "$f" name)" = "$a" ]; then ok "agent $a is named"; else bad "agent $a is named"; fi
done
tools=$(fm $cp/agents/backroom-kit-reviewer.md tools)
case "$tools" in *Edit*|*Write*|"") bad "the kit reviewer cannot edit ($tools)" ;; *) ok "the kit reviewer cannot edit" ;; esac

has() { # has <text> <file>...: some file contains text
  local t=$1; shift
  if cat "$@" 2>/dev/null | grep -qF -- "$t"; then ok "$* has $t"; else bad "$* has $t"; fi
}
ship=$cp/commands/ship.md
for t in 'git push -u origin' 'gh pr merge' '--merge'; do has "$t" "$ship"; done
for t in --force --admin --squash --rebase --delete-branch; do
  if grep -F -- "$t" "$ship" 2>/dev/null | grep -v '[Nn]ever' | grep -q .; then
    bad "ship uses $t only to forbid it"; else ok "ship uses $t only to forbid it"; fi
done
# The "Nothing was committed after the review" rule, up to the next numbered item.
after_review=$(awk '/Nothing was committed after the review/{p=1;print;next} p&&/^[0-9]+\. /{exit} p' "$ship" 2>/dev/null | tr '\n' ' ')
for t in 'git diff --name-only' 'docs/tasks/<slug>/review.md' '/backroom:review <slug>'; do
  case "$after_review" in *"$t"*) ok "ship's after-review rule has $t" ;; *) bad "ship's after-review rule has $t" ;; esac
done
for t in 'VERDICT: PASS' 'VERDICT: BLOCKING' backroom-kit-models backroom-kit-review; do
  has "$t" $cp/commands/review.md $cp/skills/backroom-kit-review/SKILL.md
done
for t in need-review 'OUTCOME: DEVIATION'; do has "$t" $cp/commands/build.md $cp/agents/backroom-kit-builder.md; done
for t in 'build: opus' 'review-plan: cliproxy/gpt-6.2-sol' 'review-spec: cliproxy/gpt-6.1-sol' 'review-standards: opus' 'review-break-it: cliproxy/gpt-6.1-sol'; do
  has "$t" $cp/commands/init.md
done
# Diagrams in specs: the design skill follows the guide, which ships beside it.
kd=$cp/skills/backroom-kit-design
for t in '${CLAUDE_PLUGIN_ROOT}/skills/backroom-kit-design/diagrams.md' 'images/<slug>-concept.drawio.svg' 'docs/tasks/<slug>/images/'; do
  has "$t" "$kd/SKILL.md"; done
play_back=$(awk '/^## 1\. Play back/{p=1;print;next} p&&/^## /{exit} p' "$kd/SKILL.md" 2>/dev/null | tr '\n' ' ')
case "$play_back" in *'concept picture'*) ok "the play-back shows the concept picture" ;; *) bad "the play-back shows the concept picture" ;; esac
for t in Concept 'User flow' Architecture Sequence State 'Screen sketch' 'Data model' '#dbeafe' 'concept-example.drawio' \
  'drawio -x -f svg -e -b 10' 'what to notice'; do has "$t" "$kd/diagrams.md"; done
has '<mxfile' "$kd/concept-example.drawio"
ps=$cp/skills/backroom-kit-plan/SKILL.md
for t in 'backroom-kit-models" <worktree> review-plan' 'Axis: Plan' 'any LATER step fails' 'needs an owner decision' '## Plan review' \
  'VERDICT: FAILED' 'one round' 'Read the verdict first' 'no verdict line' mktemp; do has "$t" "$ps"; done
rs=$cp/skills/backroom-kit-review/SKILL.md
# The recheck section of the review skill, up to the next "## " heading.
recheck=$(awk '/^## 7\. Recheck/{p=1;print;next} p&&/^## /{exit} p' "$rs" 2>/dev/null | tr '\n' ' ')
for t in 'Axis: Recheck' 'git merge-base --is-ancestor' 'Full review:' '300' 'other paths' 'origin/dev...HEAD' 'run the full review' \
  'git merge-base origin/dev <full>' 'every change in `Diff:`' \
  'decision record' "':!docs/tasks/<slug>/review.md'"; do
  case "$recheck" in *"$t"*) ok "recheck has $t" ;; *) bad "recheck has $t" ;; esac
done
has '--recheck' $cp/commands/review.md
has '/backroom:review <slug> --recheck' $cp/commands/build.md
for t in 'Axis: Plan' 'Axis: Recheck'; do has "$t" $cp/agents/backroom-kit-reviewer.md; done
ds=$cp/skills/backroom-kit-deslop/SKILL.md
for t in 'origin/dev...HEAD' 'refactor: deslop <slug>' 'OUTCOME: DONE nothing to clean' 'OUTCOME: FAILED' \
  'Sources:' pstack 'behaviour unchanged' 'try/catch' 'early return' '## Tests'; do has "$t" "$ds"; done
if grep -F 'git reset' "$ds" 2>/dev/null | grep -v '[Nn]ever' | grep -q .; then
  bad "deslop names git reset only to forbid it"; else ok "deslop names git reset only to forbid it"; fi
b=$cp/commands/build.md
# Section 3 of build.md, up to the next "## " heading.
deslop_step=$(awk '/^## 3\. /{p=1;print;next} p&&/^## /{exit} p' "$b" 2>/dev/null | tr '\n' ' ')
for t in backroom-kit-deslop 'Work: Deslop the branch diff' 'deslop skipped: <reason>' 'git revert --no-edit' 'git status --porcelain'; do
  case "$deslop_step" in *"$t"*) ok "build's deslop step has $t" ;; *) bad "build's deslop step has $t" ;; esac
done
case "$deslop_step" in *'git reset'*) bad "build's deslop step has no git reset" ;; *) ok "build's deslop step has no git reset" ;; esac
n_builder=$(grep -n '^## 2\. Start one builder' "$b" | cut -d: -f1)
n_deslop=$(grep -n '^## 3\. .*[Dd]eslop' "$b" | cut -d: -f1)
n_review=$(grep -n '^## 4\. Hand off to review' "$b" | cut -d: -f1)
if [ -n "$n_builder" ] && [ -n "$n_deslop" ] && [ -n "$n_review" ] && [ "$n_builder" -lt "$n_deslop" ] && [ "$n_deslop" -lt "$n_review" ]; then
  ok "build runs deslop after the builder and before review"; else bad "build runs deslop after the builder and before review"; fi
has 'Work: Deslop' $cp/agents/backroom-kit-builder.md
# shellcheck disable=SC2086
if grep -lF 'docs/superpowers/decisions' $kit_files 2>/dev/null | grep -q .; then
  bad "no kit file points at docs/superpowers/decisions"; else ok "no kit file points at docs/superpowers/decisions"; fi

exit "$fail"
