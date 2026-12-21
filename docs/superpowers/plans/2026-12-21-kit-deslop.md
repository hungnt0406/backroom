Mode: single
Developer model: cliproxy/claude-sonnet-5-5
Reviewer model: gpt-6.1-sol

# Kit Deslop Implementation Plan

> **For agentic workers:** Implement every task in order, in one run. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `/backroom:build` runs a new `backroom-kit-deslop` skill as its last build step, after every plan task and before review.

**Architecture:** A new skill `claude-plugin/skills/backroom-kit-deslop/SKILL.md` holds the deslop rules. `claude-plugin/commands/build.md` gets a new section between "2. Start one builder" and "3. Hand off to review" (renumbered 4) that starts one fresh `backroom-kit-builder` with `Work: Deslop the branch diff (load the backroom-kit-deslop skill)`. The builder agent learns that `Work:` value. `install.sh` already copies every folder under `claude-plugin/skills/`, so it needs no change; only its test gains the new skill.

**Tech Stack:** Markdown (Claude Code plugin: commands, skills, agents), bash 3.2 tests.

**Spec:** `docs/superpowers/specs/2026-12-21-kit-deslop-design.md`

## Global Constraints

- Test command: `bash tests/run.sh` from the repo root must print `ALL PASSED`.
- Shell: bash, `set -uo pipefail`, macOS bash 3.2. No new dependencies.
- Never `git reset` or any history rewrite in the deslop step; undo a deslop commit only with `git revert --no-edit`.
- Commit message for a deslop pass, exactly: `refactor: deslop <slug>`.
- Outcome lines, exactly: `OUTCOME: DONE`, `OUTCOME: DONE nothing to clean`, `OUTCOME: FAILED <reason>`.
- Owner message on a failed pass, exactly: `deslop skipped: <reason>`.
- Diff base: `origin/dev` (`git diff origin/dev...HEAD`).
- Unchanged: `claude-plugin/commands/review.md`, `ship.md`, `claude-plugin/skills/backroom-kit-review/`, `profiles/`, `install.sh`.

## File Structure

```
claude-plugin/skills/backroom-kit-deslop/SKILL.md   the deslop rules (Task 1)
claude-plugin/agents/backroom-kit-builder.md        knows Work: Deslop (Task 2)
claude-plugin/commands/build.md                     new step 3, review becomes 4 (Task 2)
tests/test_kit_files.sh                             checks (Tasks 1-2)
tests/test_install.sh                               installed skill (Task 3)
CHANGELOG.md, docs/usage.md                         docs (Task 3)
```

---

### Task 1: The `backroom-kit-deslop` skill

**Files:**
- Create: `claude-plugin/skills/backroom-kit-deslop/SKILL.md`
- Test: `tests/test_kit_files.sh`

**Interfaces:**
- Produces: skill name `backroom-kit-deslop`; outcome lines and commit message as in Global Constraints.

- [ ] **Step 1: Write the failing test.** In `tests/test_kit_files.sh`, add `backroom-kit-deslop` to the `for s in backroom-kit-design ...` skills loop (named and described). After the existing `has` checks add:

```bash
ds=$cp/skills/backroom-kit-deslop/SKILL.md
for t in 'origin/dev...HEAD' 'refactor: deslop <slug>' 'OUTCOME: DONE nothing to clean' 'OUTCOME: FAILED' \
  'Sources:' pstack 'behaviour unchanged' 'try/catch' 'early return' '## Tests'; do has "$t" "$ds"; done
if grep -F 'git reset' "$ds" 2>/dev/null | grep -v '[Nn]ever' | grep -q .; then
  bad "deslop names git reset only to forbid it"; else ok "deslop names git reset only to forbid it"; fi
```

- [ ] **Step 2: Run** `bash tests/test_kit_files.sh`. Expected: FAIL on the new lines.

- [ ] **Step 3: Write the skill.** Frontmatter `name: backroom-kit-deslop`, `description: Use for the deslop step of /backroom:build. Removes AI slop the feature branch added to its code, keeping behaviour unchanged, then reruns the tests and commits once.` Body, in our own words, sections:
  - `Sources:` pstack `deslop` (poteto, cursor-team-kit): scope, focus areas, guardrails.
  - **Scope:** code files in `git diff --name-only origin/dev...HEAD`; only lines the branch added or changed (`git diff origin/dev...HEAD`). Never edit Markdown, anything under `docs/`, or test fixtures.
  - **Remove:** comments that add nothing or break the file's style; defensive checks and `try/catch` on trusted internal paths; casts (such as `any`) used only to bypass the type checker; deep nesting an early return flattens; patterns inconsistent with the surrounding file.
  - **Keep:** behaviour unchanged; minimal edits, not rewrites; checks at real boundaries (user input, network, files, environment, exit codes).
  - **Prove:** run the `## Tests` command from `AGENTS.md`, and the `e2e:` command when set. All pass → one commit `refactor: deslop <slug>`. Nothing changed → no commit.
  - **On failure:** discard the uncommitted edits (`git checkout -- <files>`; remove only files you created), commit nothing. Never `git reset`, never rewrite history.
  - **End:** a 1 to 3 sentence summary, then exactly one line: `OUTCOME: DONE`, `OUTCOME: DONE nothing to clean` or `OUTCOME: FAILED <reason>`.

- [ ] **Step 4: Run** `bash tests/test_kit_files.sh`. Expected: no FAIL.
- [ ] **Step 5: Commit** `feat: backroom-kit-deslop skill`.

### Task 2: The deslop step in `/backroom:build`

**Files:**
- Modify: `claude-plugin/commands/build.md`, `claude-plugin/agents/backroom-kit-builder.md`
- Test: `tests/test_kit_files.sh`

**Interfaces:**
- Consumes: the skill from Task 1.
- Produces: `Work: Deslop the branch diff (load the backroom-kit-deslop skill)`.

- [ ] **Step 1: Write the failing test.** Add to `tests/test_kit_files.sh`:

```bash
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
```

- [ ] **Step 2: Run** `bash tests/test_kit_files.sh`. Expected: FAIL on the new lines.

- [ ] **Step 3: Edit `build.md`.** Insert `## 3. Deslop` after section 2; rename `## 3. Hand off to review` to `## 4. Hand off to review`. Section 3 says:
  - Runs only after `OUTCOME: DONE` and its checks passed. Save `git rev-parse HEAD` as the pre-deslop commit.
  - Start one fresh `backroom-kit-builder` on the same model with the section 2 prompt, but `Work: Deslop the branch diff (load the backroom-kit-deslop skill)`.
  - `OUTCOME: DONE`: `git status --porcelain` prints nothing and `git log --oneline <pre-deslop>..HEAD` shows exactly one commit; otherwise treat as failed.
  - `OUTCOME: DONE nothing to clean`: no new commit, go on.
  - `OUTCOME: FAILED <reason>` (or a failed check): if `git status --porcelain` prints anything, discard those uncommitted edits; for each commit in `<pre-deslop>..HEAD`, newest first, run `git revert --no-edit <commit>`. Never `git reset`. Tell the owner `deslop skipped: <reason>`. No retry.
  - Then go on to section 4. The fix round in section 4 does not run deslop again.
  - Section 4's report to the owner says whether deslop committed, found nothing, or was skipped.

- [ ] **Step 4: Edit `backroom-kit-builder.md`.** Add a `## Deslop` section before `## Reviewer findings`: if `Work:` is `Deslop the branch diff ...`, do not run the per-task loop; load the `backroom-kit-deslop` skill, follow it, and end with its outcome line.

- [ ] **Step 5: Run** `bash tests/test_kit_files.sh` then `bash tests/run.sh`. Expected: no FAIL, `ALL PASSED`.
- [ ] **Step 6: Commit** `feat: /backroom:build runs deslop before review`.

### Task 3: Install check and docs

**Files:**
- Modify: `tests/test_install.sh` (kit skills loop near line 1080), `CHANGELOG.md`, `docs/usage.md` (line ~148)

- [ ] **Step 1: Write the failing test.** In `tests/test_install.sh`, add `backroom-kit-deslop` to `for s in backroom-kit-design backroom-kit-plan backroom-kit-review e2e-creation; do`.
- [ ] **Step 2: Run** `bash tests/test_install.sh`. Expected: PASS already (install.sh copies every skill folder). If it FAILs, stop: that is a deviation.
- [ ] **Step 3: Docs.** `docs/usage.md` step 4: after the builder, a fresh builder runs `backroom-kit-deslop` over the branch diff (code only), reruns the tests and commits `refactor: deslop <slug>`; on failure its edits are dropped and you see `deslop skipped: <reason>`. `CHANGELOG.md`: one bullet at the top of the unreleased list naming the skill, the step and pstack's deslop as its source.
- [ ] **Step 4: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.
- [ ] **Step 5: Commit** `docs: deslop step in the Claude kit`.
