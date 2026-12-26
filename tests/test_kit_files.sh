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
for c in init design plan flow build review e2e ship tend; do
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
for t in '`/backroom:flow --ship` runs `/backroom:ship`' 'build: opus' 'review-plan: cliproxy/gpt-6.2-sol' 'review-spec: cliproxy/gpt-6.2-sol' 'review-standards: opus' 'review-break-it: cliproxy/gpt-6.2-sol'; do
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
for t in 'VERDICT: FAILED no output' 'VERDICT: FAILED still running' 'Run that axis once more' 'after <model> was stopped'; do has "$t" "$rs"; done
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
fl=$cp/commands/flow.md
flow_section() { # flow_section <heading prefix>: that section of flow.md on one line, up to the next "## " heading
  awk -v h="## $1" 'index($0,h)==1{p=1;print;next} p&&/^## /{exit} p' "$fl" 2>/dev/null | tr -s '\n ' ' '
}
flow_has() { # flow_has <heading prefix> <text>...: the section holds every text, in this order
  local h=$1 rest t; shift
  rest=$(flow_section "$h")
  for t in "$@"; do
    case "$rest" in *"$t"*) ok "flow section $h has $t"; rest=${rest#*"$t"} ;; *) bad "flow section $h has $t (in order)" ;; esac
  done
}
has '$ARGUMENTS' "$fl"
for f in commands/design.md commands/plan.md skills/backroom-kit-design/SKILL.md skills/backroom-kit-plan/SKILL.md; do
  has '`/backroom:flow <slug>`' "$cp/$f"
done
flow_has '1. ' 'Take `--ship` and `--merge` off the arguments first' '`--merge` without `--ship`' 'Slug: as given' 'the feature being designed in this session' "current branch's \`feature/<slug>\`" 'otherwise ask' \
  '`git status --porcelain` prints nothing' 'backroom-kit-models" <worktree> build' 'Waiting for the owner' \
  'does not start with `Approved`: do "Approve"' 'whichever row below matches' 'ends `VERDICT: PASS`' \
  'take the first row that matches, and tell the owner which one' '| `review.md` | section 5' \
  '| `plan.md` with a `## Plan review` section | section 4 |' '| `plan.md` without one | the plan review (section 2), then section 4 |' \
  '| `spec.md` | section 2, from "Plan" |' '| A design under way in this session' \
  '| None of these | change nothing, say to run `/backroom:design` first, and stop |'
flow_has '2. ' backroom-kit-design 'ask everything still open' 'wait for the answers' 'NEEDS CLARIFICATION' \
  'Skip section 8: do not ask for approval' 'first ask any question still open' \
  '**Status:** Approved by the owner through /backroom:flow, YYYY-MM-DD' 'docs: approve the spec for <slug>' \
  backroom-kit-plan 'sections 1 to 4' 'use section 3 below instead'
flow_has '3. ' '**hard stop**' 'contradicts an answer the owner gave or the spec they approved' 'adds a dependency' \
  'risks losing or corrupting data' 'weakens security' 'When unsure, it is a hard stop' \
  'docs/tasks/<slug>/need-review/YYYY-MM-DD-<topic>.md' 'take the option you would recommend' 'docs: decide <topic> for <slug>' \
  'new task at the end of the plan' 'write `Waiting for the owner` under **Decision**' \
  'Retry: the last builder stopped for a decision: <reason>' 'Save a new start commit after the `docs: decide` commit' \
  '`Decisions: <paths of the decided records>`' 'The same deviation again after its decision is a hard stop'
flow_has '4. ' 'commands/build.md' 'steps 1, 2 and 3 only' 'Never its step 4' '`OUTCOME: DEVIATION`: use section 3' \
  'git log --diff-filter=A --format=%H -- docs/tasks/<slug>/plan.md' "git log --oneline <that commit>..HEAD -- . ':!docs/tasks/<slug>'" \
  'Retry: an earlier run stopped before the plan was finished.' 'Tasks already committed stay done.' \
  'No new commit is fine only when the builder names, for every plan task, the commit'
# The steps of build.md that the flow names.
for t in '## 1. Check the inputs' '## 2. Start one builder' '## 3. Deslop' '## 4. Hand off to review'; do has "$t" "$b"; done
flow_has '5. ' 'at most 5 rounds' 'Count from 1 in every run' backroom-kit-review 'is run once more before the report is written' \
  'Round <r> of 5: <PASS or BLOCKING n>' 'Take the first that applies' '- `VERDICT: PASS`: go to section 6. Commit nothing more' \
  '- A reviewer crashed twice: stop. Never send a builder to fix a crash' '- A blocking finding is still open after two fix attempts' \
  '- This was round 5: stop, with no further fix' '- Otherwise fix, then start the next round' \
  '**Fix.**' 'Work: Fix exactly these reviewer findings, nothing else:' 'word for word' 'failing tests or e2e' 'scenarios with no evidence' \
  'Never run deslop again' '**Starting from an earlier review.**' 'git diff --name-only <reviewed>..HEAD' 'start with round 1' \
  'The last line is `VERDICT: PASS`: go to section 6' '- Otherwise: start with a fix, then round 1'
flow_has '6. ' 'Without `--ship`, skip this section' 'only after a `VERDICT: PASS`' 'pass it on to ship' 'Without it, nothing is merged' \
  'commands/ship.md' 'sections 1 to 3' 'tend included' 'If a ship check fails' 'Do not fix a failed ship check' '`/backroom:flow <slug> --ship` tries again'
flow_has '7. ' 'the rounds used' 'why the flow stopped' 'what still blocks' 'the minor findings' deslop 'the plan went unreviewed' \
  'any commit that no review has checked' '`git status --porcelain` prints' 'docs/tasks/<slug>/need-review/' "tend's own report" '`/backroom:ship <slug>` after a PASS'
flow_has Never 'Never merge without `--merge`, and then only into `dev`' 'never rewrite history' 'Never push or open a pull request without `--ship`'
# The sections of ship.md that the flow names.
for t in '## 1. Before pushing' '## 2. Push and PR' '## 3. After the PR opens'; do has "$t" "$ship"; done
for t in 'git push' 'gh pr' 'git merge'; do
  if [ ! -f "$fl" ] || grep -qF "$t" "$fl"; then bad "flow has no $t"; else ok "flow has no $t"; fi
done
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

# Ship enters tend at its step 1 (Start), which sets the start time and counters.
for t in 'from its step 1' 'passing `--merge` on'; do
  case "$ship3" in *"$t"*) ok "ship step 3 hands off with: $t" ;; *) bad "ship step 3 hands off with: $t" ;; esac
done
case "$ship3" in *'from its step 3'*) bad "ship step 3 does not skip tend's Start" ;; *) ok "ship step 3 does not skip tend's Start" ;; esac
start_sec=$(awk '/^## 1\. /{p=1;print;next} p&&/^## /{exit} p' "$tf" 2>/dev/null | tr '\n' ' ')
for t in 'Note the start time' 'Fix rounds used: 0' 'already open' 'per-head check history' 'reuse'; do
  case "$start_sec" in *"$t"*) ok "tend Start has $t" ;; *) bad "tend Start has $t" ;; esac
done

exit "$fail"
