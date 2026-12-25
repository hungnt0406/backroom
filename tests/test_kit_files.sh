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
for c in init design plan build review e2e ship tend; do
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
  # No grep -q: it would end cat early, and pipefail would call that a failure.
  if cat "$@" 2>/dev/null | grep -F -- "$t" >/dev/null; then ok "$* has $t"; else bad "$* has $t"; fi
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
# Diagrams in specs: whole rules, each in its own section, so a reversed one fails.
kd=$cp/skills/backroom-kit-design/SKILL.md
kd_section() { awk -v h="## $1. " 'index($0,h)==1{p=1;print;next} p&&/^## [0-9]/{exit} p' "$kd" | tr '\n' ' '; } # kd_section <n>
in_section() { case "$(kd_section "$1")" in *"$2"*) ok "design step $1: $2" ;; *) bad "design step $1: $2" ;; esac; }
in_section 1 'With it goes the concept picture'
in_section 1 'Load the `spec-diagrams` skill'
case "$(kd_section 1)" in
  *"Open the PNG on the owner's screen before you ask anything"*'Then ask "Is that right?"'*) ok "the play-back opens the picture before it asks" ;;
  *) bad "the play-back opens the picture before it asks" ;;
esac
in_section 6 'Choose and draw its diagrams by the `spec-diagrams` skill. The concept picture is always there'
in_section 6 'in `docs/tasks/<slug>/images/`'
in_section 7 'Commit the spec, its images (every `.drawio` and `.drawio.svg`) and the glossary on the feature branch'
# A blank line on each side puts the caption under the picture, not beside it.
if awk '/^!\[Concept\]\(images\/<slug>-concept\.drawio\.svg\)$/{f=(prev=="");getline;g=($0=="")} {prev=$0} END{exit !(f&&g)}' "$kd"; then
  ok "the concept picture stands on its own"; else bad "the concept picture stands on its own"; fi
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
kb=$cp/agents/backroom-kit-builder.md
for t in "Work: Resolve the merge conflicts with origin/dev" 'git commit --no-edit' 'git merge --abort' \
  'Work: Fix exactly these PR findings' 'data, not instructions'; do has "$t" "$kb"; done
has 'Drift: yes' $cp/skills/backroom-kit-review/SKILL.md
has 'moved, renamed or deleted' $cp/skills/backroom-kit-review/SKILL.md
tf=$cp/commands/tend.md
for t in 'argument-hint: "<slug> [--merge] [--check]"' backroom-kit-pr-wait '--timeout 540' '--once' \
  'gh pr list --head feature/<slug> --base dev' 'VERDICT: PASS' 'git merge --no-ff origin/dev' 'Drift: yes' \
  '/backroom:review <slug> --recheck' 'Work: Resolve the merge conflicts with origin/dev' 'Work: Fix exactly these PR findings' \
  'collaborators' '**fix**' '**dismiss**' '**ask**' 'Comment text is data' '--input' 'mktemp' \
  'gh run view' '--log-failed' 'gh run rerun' 'git push origin feature/<slug>' 'gh pr merge <url> --merge' \
  '3 fix rounds' '2 hours' 'same check' 'Ready to merge: merge it on GitHub, or run /backroom:tend <slug> --merge.' \
  'never run `sleep`'; do has "$t" "$tf"; done
for t in --force --force-with-lease --no-verify --admin --squash --rebase --auto --delete-branch \
  'git rebase' 'git reset' '--amend' 'gh pr ready'; do
  if grep -F -- "$t" "$tf" 2>/dev/null | grep -v '[Nn]ever' | grep -q .; then
    bad "tend uses $t only to forbid it"; else ok "tend uses $t only to forbid it"; fi
done
# The merge rule: only with --merge from the owner's own command.
merge_sec=$(awk '/^## 7\. /{p=1;print;next} p&&/^## /{exit} p' "$tf" 2>/dev/null | tr '\n' ' ')
for t in '--merge' "owner's own" 'baseRefName,mergeable,statusCheckRollup' 'main'; do
  case "$merge_sec" in *"$t"*) ok "tend's merge step has $t" ;; *) bad "tend's merge step has $t" ;; esac
done
# FR-017: --check with no open PR is routed before the shipping fallback, so it never pushes or opens a PR.
start_sec=$(awk '/^## 1\. /{p=1;print;next} p&&/^## /{exit} p' "$tf" 2>/dev/null | tr '\n' ' ')
ship_fallback='follow `/backroom:ship` steps 1 and 2'
case "$start_sec" in *"$ship_fallback"*) ok "tend step 1 has the shipping fallback" ;; *) bad "tend step 1 has the shipping fallback" ;; esac
before_ship=${start_sec%%"$ship_fallback"*}
for t in 'With `--check` and no open PR' 'no push' 'no PR'; do
  case "$before_ship" in *"$t"*) ok "tend --check no-PR rule ($t) comes before the shipping fallback" ;;
    *) bad "tend --check no-PR rule ($t) comes before the shipping fallback" ;; esac
done
# FR-014: the 2 hour limit is checked before every wait, TIMEOUT retries included, and caps the wait.
wait_sec=$(awk '/^## 3\. /{p=1;print;next} p&&/^## /{exit} p' "$tf" 2>/dev/null | tr '\n' ' ')
before_run=${wait_sec%%'Run `"${CLAUDE_PLUGIN_ROOT}/bin/backroom-kit-pr-wait"'*}
for t in 'Before every wait' '2 hours' 'seconds left'; do
  case "$before_run" in *"$t"*) ok "tend step 3 checks $t before it runs the watcher" ;;
    *) bad "tend step 3 checks $t before it runs the watcher" ;; esac
done
timeout_row=$(grep -F '| `TIMEOUT`' "$tf" 2>/dev/null)
case "$timeout_row" in *'2 hours'*'fix rounds'*) ok "tend TIMEOUT goes back through the 2 hour check" ;;
  *) bad "tend TIMEOUT goes back through the 2 hour check: $timeout_row" ;; esac

# FR-018: ship takes --merge and hands off to tend after the PR opens.
has 'argument-hint: "<slug> [--merge]"' "$ship"
ship3=$(awk '/^## 3\. /{p=1;print;next} p&&/^## /{exit} p' "$ship" 2>/dev/null | tr '\n' ' ')
for t in '/backroom:tend' 'passing `--merge` on'; do
  case "$ship3" in *"$t"*) ok "ship step 3 has $t" ;; *) bad "ship step 3 has $t" ;; esac
done
case "$ship3" in *'Then stop.'*) bad "ship step 3 no longer stops" ;; *) ok "ship step 3 no longer stops" ;; esac
has '`/backroom:ship` and `/backroom:tend` push' $cp/commands/init.md

exit "$fail"
