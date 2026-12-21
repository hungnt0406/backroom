Mode: single
Developer model: cliproxy/claude-opus-5-5
Reviewer model: gpt-6.1-sol

# Claude Kit Implementation Plan

> **For agentic workers:** Implement every task in order, in one run. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Backroom's Claude Code plugin gets seven `/backroom:*` kit commands (init, design, plan, build, review, e2e, ship), four kit skills, two kit subagents and two small scripts, and `install.sh` puts them into the plugin it already assembles.

**Architecture:** Command files live in `claude-plugin/commands/`, skills in `claude-plugin/skills/<name>/SKILL.md`, subagents in `claude-plugin/agents/`, scripts in `claude-plugin/bin/`. `install.sh`'s `assemble_marketplace` copies the commands and skills into the plugin beside the generated `pm.md`. Reviewers whose model is `provider/model` run through opencode via `backroom-kit-review`; plain Claude names run as the `backroom-kit-reviewer` subagent. Models come from `## Models` in the project's `AGENTS.md`, read by `backroom-kit-models`.

**Tech Stack:** bash 3.2 (macOS), git, sed, grep, Claude Code plugin format (`commands/*.md` with YAML frontmatter, `skills/<name>/SKILL.md`, `agents/*.md`), opencode CLI.

**Spec:** `docs/superpowers/specs/2026-12-20-claude-kit-design.md`. Rules files that are part of the spec: `docs/tasks/build-rules.md`, `docs/tasks/e2e-creation.md`, `docs/tasks/ship-rules.md`.

## Global Constraints

- Test command: `bash tests/run.sh` from the repo root must print `ALL PASSED`.
- Shell scripts: bash, `set -uo pipefail`, run on macOS bash 3.2. No `jq`, no `python` in shipped scripts. No new dependencies.
- Tests use fakes (fake `opencode`, fake `claude`); no test runs a real model. Do not run `install.sh` for real.
- Unchanged: `profiles/`, `claude-plugin/pm.md`, `claude-plugin/commands-header.md`, `claude-plugin/hooks/`, `bin/backroom-claude`, `bin/run-*.sh`, the generated `commands/pm.md`.
- Default models, exactly: `build: opus`, `review-spec: cliproxy/gpt-6.1-sol`, `review-standards: opus`, `review-break-it: cliproxy/gpt-6.1-sol`.
- Kit records: `docs/tasks/<slug>/spec.md`, `plan.md`, `review.md`, `need-review/`.
- Verdict lines, exactly: `VERDICT: PASS`, `VERDICT: BLOCKING <n>`, `VERDICT: FAILED <reason>`.
- Only `/backroom:ship` pushes (`git push -u origin <feature branch>`); merge only on the owner's explicit request with `gh pr merge <url> --merge`. Never `--force`, `--admin`, squash, rebase, `--delete-branch`, never `main`.

## File Structure

```
claude-plugin/bin/backroom-kit-models        read ## Models (Task 1)
claude-plugin/bin/backroom-kit-review        one opencode reviewer run (Task 2)
claude-plugin/agents/backroom-kit-builder.md   builder subagent (Task 3)
claude-plugin/agents/backroom-kit-reviewer.md  Claude reviewer subagent (Task 3)
claude-plugin/skills/backroom-kit-design/SKILL.md   (Task 3)
claude-plugin/skills/backroom-kit-plan/SKILL.md     (Task 3)
claude-plugin/skills/backroom-kit-review/SKILL.md   (Task 3)
claude-plugin/skills/e2e-creation/SKILL.md          (Task 3)
claude-plugin/commands/{init,design,plan,build,review,e2e,ship}.md (Task 3)
install.sh                                  copy commands and skills (Task 4)
tests/test_kit_models.sh, tests/test_kit_review.sh, tests/test_kit_files.sh (Tasks 1-3)
tests/test_install.sh                       plugin has kit files (Task 4)
README.md, docs/usage.md, CHANGELOG.md      (Task 5)
```

---

### Task 1: `backroom-kit-models`

**Files:**
- Create: `claude-plugin/bin/backroom-kit-models` (executable)
- Test: `tests/test_kit_models.sh`

**Interfaces:**
- Produces: `backroom-kit-models <repo> <role>`; role is `build|review-spec|review-standards|review-break-it`. Prints the model on stdout, one line. Exit 0. Missing `AGENTS.md`, missing `## Models` section, or missing role line: prints `inherit`, and `backroom-kit-models: no <role> in <repo>/AGENTS.md, using inherit` on stderr. Bad role or wrong argument count: usage on stderr, exit 2.

- [ ] **Step 1: Write the failing test** `tests/test_kit_models.sh` (same `ok`/`bad`/`fail` style as `tests/test_run_opencode.sh`, temp dir, trap). Cases:
  - AGENTS.md with `## Models` and lines `- build: opus`, `- review-spec: cliproxy/gpt-6.1-sol` (a leading `- ` is allowed and stripped; also accept the line without `- `) → `build` prints `opus`, `review-spec` prints `cliproxy/gpt-6.1-sol`.
  - A `review-spec:` line under a different section (`## Tests`) is ignored: only lines between `## Models` and the next `## ` heading count.
  - Missing role line → stdout `inherit`, stderr mentions `using inherit`.
  - No AGENTS.md → `inherit`.
  - Role `nope` → exit 2.
  - Trailing spaces and CRLF are trimmed.
- [ ] **Step 2:** `bash tests/test_kit_models.sh` fails (script missing).
- [ ] **Step 3: Implement** with `sed -n '/^## Models[[:space:]]*$/,/^## /p'`, then `grep` for `^[-*]?[[:space:]]*<role>:`, strip prefix, `tr -d '\r'`, trim.
- [ ] **Step 4:** test passes; `bash tests/run.sh` prints `ALL PASSED`.
- [ ] **Step 5: Commit** `feat: backroom-kit-models reads the kit models from AGENTS.md`.

### Task 2: `backroom-kit-review`

**Files:**
- Create: `claude-plugin/bin/backroom-kit-review` (executable)
- Test: `tests/test_kit_review.sh`

**Interfaces:**
- Produces: `backroom-kit-review <worktree> <model> <prompt-file>`. Runs `"${OPENCODE_BIN:-opencode}" run --dir <worktree> -m <model> "<prompt>"` with `OPENCODE_DISABLE_CLAUDE_CODE_SKILLS=1`, output to a log in `${BACKROOM_LOG_DIR:-${TMPDIR:-/tmp}/backroom-logs}`, prints `LOG: <path>` on stderr. On stdout: the log with ANSI escapes removed and every line starting with `VERDICT:` removed, then exactly one final line: the last valid `VERDICT: PASS` / `VERDICT: BLOCKING <n>` (n digits) found in the log, skipping lines containing `<n>` or `<reason>` (prompt echoes). Non-zero exit of opencode → `VERDICT: FAILED opencode exited with status <rc>`. No valid line → `VERDICT: FAILED no verdict line`. Bad arguments → usage, exit 2. Always exit 0 otherwise.

- [ ] **Step 1: Write the failing test** with a fake opencode (copy the pattern in `tests/test_run_opencode.sh`: fake writes its args to `$FAKE_ARGS`, prints `$FAKE_OUT`, exits `$FAKE_RC`). Cases: pass; `VERDICT: BLOCKING 2`; a prompt echo `VERDICT: BLOCKING <n>` followed by `VERDICT: PASS` → PASS; crash rc 3 → FAILED with status 3; no verdict → `VERDICT: FAILED no verdict line`; the last line of stdout is the only `VERDICT:` line; args include `run`, `--dir`, the worktree, `-m`, the model; env var set to 1; `LOG:` on stderr; missing prompt file → exit 2.
- [ ] **Step 2:** test fails.
- [ ] **Step 3: Implement**, modelled on `bin/run-opencode.sh`.
- [ ] **Step 4:** test passes; `bash tests/run.sh` prints `ALL PASSED`.
- [ ] **Step 5: Commit** `feat: backroom-kit-review runs one opencode reviewer`.

### Task 3: Kit commands, skills and subagents

**Files:**
- Create: the seven `claude-plugin/commands/*.md`, four skills, two agents (see File Structure)
- Test: `tests/test_kit_files.sh`

**Interfaces:**
- Consumes: `backroom-kit-models`, `backroom-kit-review` (call them as `"${CLAUDE_PLUGIN_ROOT}/bin/<name>"`).
- Produces: command names `init design plan build review e2e ship`; skill names `backroom-kit-design backroom-kit-plan backroom-kit-review e2e-creation`; agent names `backroom-kit-builder backroom-kit-reviewer`.

Content (each file plain, imperative, Backroom's writing style; every rule below must appear):

- `commands/init.md`: user story 1 of the spec. Finds the test command from the repo (package scripts, Makefile, `tests/run.sh`, README) and asks only if it cannot; writes or completes `AGENTS.md` sections `## Tests`, `## Branches`, `## Conventions`, `## Records`, `## Models` (the four default lines), never rewriting existing text; creates `GLOSSARY.md` and `docs/tasks/`; commits on the current branch.
- `commands/design.md` + skill `backroom-kit-design`: user story 2. Steps: play back goal and problem, wait for yes; create `feature/<slug>` and worktree `.worktrees/feature/<slug>` from `origin/dev` (stop and ask if the branch exists); look up facts in the code (never ask the owner a fact); grill in numbered rounds, each question with a recommendation, "yes" accepts; prototype in a throwaway folder (outside the repo) when an experiment can settle a choice; write `docs/tasks/<slug>/spec.md` from Backroom's spec template structure (Summary, User stories with Given/When/Then, Architecture, Requirements, Failure handling, Success criteria, Assumptions, Out of scope), no `NEEDS CLARIFICATION` left; add terms to `GLOSSARY.md`; commit; ask for approval. Credit sources in a short "Sources" line: Superpowers brainstorming, Matt Pocock grilling, pstack in-your-own-words / prototype.
- `commands/plan.md` + skill `backroom-kit-plan`: user story 3. Interfaces section first (callers, types, module shape); tasks as vertical slices with `Waits on:`, `Seams:`, `Proof:` fields; removals and prefactoring first; no file paths that will go stale in ticket prose except the Files list; writes `docs/tasks/<slug>/plan.md`; commits; no approval asked.
- `commands/build.md` + agent `backroom-kit-builder` (tools: Read, Edit, Write, Bash, Glob, Grep, Skill; `model: inherit`, the command passes the `build:` model): user story 4 and every rule in `docs/tasks/build-rules.md` (fixed rules, stop on deviation to `docs/tasks/<slug>/need-review/`, commit checks per task, one retry, reviewer findings word for word, handoff to review with one fix round), plus TDD at the plan's seams (one test, minimal code, repeat; no tautological tests; no mocks of internals), smallest change, proof by running, e2e when `AGENTS.md` has `e2e:`. The builder ends with `OUTCOME: DONE`, `OUTCOME: DEVIATION <reason>` or `OUTCOME: FAILED <reason>`.
- `commands/review.md` + skill `backroom-kit-review` + agent `backroom-kit-reviewer` (tools: Read, Bash, Glob, Grep, Skill; no Edit/Write): user story 5. Diff `origin/dev...HEAD`; run three reviewers in parallel (Spec, Standards with Matt Pocock's smell baseline, Break-it proving each finding by a run); per reviewer, get the model with `backroom-kit-models . review-<axis>`, and if it contains `/` run `backroom-kit-review` with a prompt file under `${TMPDIR:-/tmp}`, else start `backroom-kit-reviewer` with that model; finding rules (in the diff, shown to happen, affects correctness/security/data/spec; smells minor); run tests and e2e if set up; map each acceptance scenario to evidence; write `docs/tasks/<slug>/review.md` with `## Spec`, `## Standards`, `## Break-it`, `Reviewed: <HEAD commit>`, final line `VERDICT: PASS` or `VERDICT: BLOCKING <n>`; a reviewer that returns `VERDICT: FAILED` makes the verdict not PASS; commit the report; never edit code.
- `commands/e2e.md` + skill `e2e-creation`: user story 6 and all of `docs/tasks/e2e-creation.md` (sources, three modes, rules for every test).
- `commands/ship.md`: user story 7 and all of `docs/tasks/ship-rules.md`.

- [ ] **Step 1: Write the failing test** `tests/test_kit_files.sh`: each of the 7 commands exists, starts with `---`, has a `description:` line in its frontmatter; each of the 4 skills has frontmatter `name:` equal to its folder and a `description:`; both agents have `name:` equal to the file name; `backroom-kit-reviewer` has no `Edit` or `Write` in `tools:`; `ship.md` contains `git push -u origin`, `gh pr merge`, `--merge`, and does not contain `--force`, `--admin`, `--squash`, `--rebase`, `--delete-branch` except on a line that also contains `Never`/`never`; `review.md` or the review skill contains `VERDICT: PASS`, `VERDICT: BLOCKING`, `backroom-kit-models`, `backroom-kit-review`; `build.md` or the builder contains `need-review` and `OUTCOME: DEVIATION`; `init.md` contains the four default model lines exactly; no kit file contains `docs/superpowers/decisions`.
- [ ] **Step 2:** test fails.
- [ ] **Step 3:** write the files.
- [ ] **Step 4:** test passes; `bash tests/run.sh` prints `ALL PASSED`.
- [ ] **Step 5: Commit** `feat: /backroom kit commands, skills and subagents`.

### Task 4: `install.sh` puts the kit into the plugin

**Files:**
- Modify: `install.sh` (`assemble_marketplace`, and the source check before changes)
- Test: `tests/test_install.sh`

**Interfaces:**
- Consumes: the files of Tasks 1-3 at `$REF`.

- [ ] **Step 1: Failing test** in `tests/test_install.sh`, next to the existing `plugin has ...` loop (~line 1059): the assembled plugin `$pl` has `commands/init.md` … `commands/ship.md`, still has `commands/pm.md`, has `skills/backroom-kit-design/SKILL.md`, `skills/backroom-kit-plan/SKILL.md`, `skills/backroom-kit-review/SKILL.md`, `skills/e2e-creation/SKILL.md` each with `.installed-by-backroom`, `agents/backroom-kit-builder.md`, `agents/backroom-kit-reviewer.md`, and executable `bin/backroom-kit-models`, `bin/backroom-kit-review`. Note: the sandbox copies `claude-plugin` already, so new files come along.
- [ ] **Step 2:** test fails.
- [ ] **Step 3: Implement** in `assemble_marketplace`, after `pm.md` is generated: archive `claude-plugin/commands` from `$REF` into `$pl` if it exists (`git cat-file -e`); for each skill dir under `claude-plugin/skills` on `$REF` (`skill_dirs claude-plugin/skills`), if `$pl/skills/<name>` already exists stop with `two skills would get the same plugin name, <name>`, else `put_skill`; `chmod +x "$pl"/bin/backroom-kit-*`. A kit command named `pm.md` must also stop the install. The `bin` folder is already archived whole.
- [ ] **Step 4:** test passes; `bash tests/run.sh` prints `ALL PASSED`.
- [ ] **Step 5: Commit** `feat: install.sh puts the kit commands and skills into the plugin`.

### Task 5: Docs

**Files:**
- Modify: `README.md`, `docs/usage.md`, `CHANGELOG.md`

- [ ] **Step 1:** `docs/usage.md` gets a section "The Claude kit" listing the seven commands in order, one line each, the `## Models` section with the four defaults and how to change them (any `provider/model` runs through opencode), that e2e is optional, and that ship merges only when asked. `README.md` gets a short paragraph linking to that section. `CHANGELOG.md` gets an entry under Unreleased.
- [ ] **Step 2:** `bash tests/run.sh` prints `ALL PASSED` (test_docs checks links).
- [ ] **Step 3: Commit** `docs: the Claude kit`.

### Task 6: Test ship's after-review check (owner decision 2026-12-21)

Tasks 1-5 are already done and committed on this branch (`f58d3a3..fa7917b`).
Do not redo them. Spec story 7.1 now says: ship passes when
`git diff --name-only <Reviewed>..HEAD` lists nothing or only
`docs/tasks/<slug>/review.md`. `claude-plugin/commands/ship.md` already says
this.

**Files:**
- Modify: `tests/test_kit_files.sh`

- [ ] **Step 1:** In `tests/test_kit_files.sh`, add checks that `ship.md`
  contains `git diff --name-only` and `docs/tasks/<slug>/review.md` on the
  "Nothing was committed after the review" rule, and still says to run
  `/backroom:review <slug>` again otherwise.
- [ ] **Step 2:** Confirm the check fails when the line is removed from a
  copy of `ship.md` (do not commit the broken copy), then passes on the real
  file.
- [ ] **Step 3:** `bash tests/run.sh` prints `ALL PASSED`.
- [ ] **Step 4: Commit** `test: ship's after-review check allows only the report`.
