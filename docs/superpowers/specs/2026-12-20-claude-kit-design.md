# Claude kit (/backroom:* commands): design

**Date:** 2026-12-20
**Status:** Approved by the owner in chat, 2026-12-20

## Summary

Backroom's Claude Code plugin gets a kit of slash commands the owner runs
himself, one step at a time: `/backroom:init`, `/backroom:design`,
`/backroom:plan`, `/backroom:build`, `/backroom:review`, `/backroom:e2e`
(optional) and `/backroom:ship`. They take the best parts of three skill kits:
Superpowers (the gated spec → plan → build process), Matt Pocock's skills
(grilling in rounds, tracer-bullet slices, two-axis review) and poteto's pstack
(play-back, architect, smallest change, proof by running, verification skill,
interrogate). The Telegram team and `/backroom:pm` stay exactly as they are.

The rules agreed in design are in `docs/tasks/build-rules.md`,
`docs/tasks/e2e-creation.md` and `docs/tasks/ship-rules.md` on this branch.
They are part of this spec.

## User stories

### 1. Set a repo up for the kit (P1)

**Independent test:** run `/backroom:init` with `claude -p` in a sample repo
that has a test script; check `AGENTS.md` and `GLOSSARY.md`.

**Acceptance scenarios**

1. **Given** a repo with no `AGENTS.md`, **when** the owner runs
   `/backroom:init`, **then** the kit finds the test command from the repo
   (asking only if it cannot), and writes `AGENTS.md` with `## Tests`,
   `## Branches`, `## Conventions`, `## Records` and `## Models`, an empty
   `GLOSSARY.md`, and the folder `docs/tasks/`, and commits them on the current
   branch.
2. **Given** a repo that already has `AGENTS.md`, **when** the owner runs
   `/backroom:init`, **then** only missing sections are added; existing text
   is never rewritten.
3. **Given** `/backroom:init` ran, **then** `## Models` holds exactly:
   `build: opus`, `review-spec: cliproxy/gpt-6.1-sol`,
   `review-standards: opus`, `review-break-it: cliproxy/gpt-6.1-sol`.

### 2. Design a feature (P1)

**Independent test:** read the command file; run it with `claude -p` on a
sample request and check the spec file exists with no `NEEDS CLARIFICATION`.

**Acceptance scenarios**

1. **Given** a request, **when** the owner runs `/backroom:design <request>`,
   **then** the kit first plays back the goal and the problem in its own words
   and waits for a yes.
2. **Given** the play-back is confirmed, **then** the kit creates
   `feature/<slug>` and its worktree from `origin/dev`, looks up every fact in
   the code itself, and asks the open decisions in numbered rounds, each with
   its recommendation, worded so "yes" accepts it.
3. **Given** a design choice a quick experiment can settle, **then** the kit
   prototypes it in a throwaway folder instead of asking, and reports the
   result.
4. **Given** the decisions are made, **then** it writes
   `docs/tasks/<slug>/spec.md` from Backroom's spec template, adds new terms to
   `GLOSSARY.md`, commits on the feature branch, and asks the owner to approve
   the spec.

### 3. Plan a feature (P1)

**Acceptance scenarios**

1. **Given** an approved spec, **when** the owner runs `/backroom:plan <slug>`,
   **then** the kit first writes an Interfaces section (how callers use the
   code, the types, the module shape), then the tasks.
2. **Then** each task is a vertical slice, names the tasks it waits on
   (`Waits on:`), names the public seams it tests, and names its proof (the
   command whose output shows it works). Removals and prefactoring come first.
3. **Then** the plan is `docs/tasks/<slug>/plan.md`, committed on the feature
   branch. The kit does not ask for plan approval; it tells the owner the plan
   is ready for `/backroom:build`.

### 4. Build a feature (P1)

**Independent test:** run the kit on the sample repo with a two-task plan and
check commits, then the review report.

**Acceptance scenarios**

1. **Given** a plan, **when** the owner runs `/backroom:build <slug>`,
   **then** one fresh `backroom-kit-builder` subagent, on the `build:` model,
   implements every task in plan order, following `docs/tasks/build-rules.md`
   (TDD at the named seams, smallest change, proof by running).
2. **Given** a task changes scope, a public interface, the data model, a
   dependency or the plan's task list, **then** the builder stops, writes
   `docs/tasks/<slug>/need-review/<date>-<topic>.md`, commits it, and the kit
   asks the owner.
3. **Given** a task fails, **then** it gets one more try with the reason; a
   second failure stops the build and reports the task and reason.
4. **Given** every task is done, **then** the kit runs `/backroom:review`;
   on blocking findings the builder fixes exactly those, once, and the kit
   stops and reports. It never runs a second fix round.
5. **Given** `AGENTS.md` has an `e2e:` line, **then** a task is done only when
   the tests and the e2e command pass.

### 5. Review a feature (P1)

**Acceptance scenarios**

1. **Given** a feature branch, **when** the owner runs
   `/backroom:review <slug>`, **then** three reviewers run in parallel on the
   diff `origin/dev...HEAD`: Spec (model `review-spec:`), Standards (model
   `review-standards:`) and Break-it (model `review-break-it:`).
2. **Given** a model starting with `cliproxy/` (or any `provider/model` form),
   **then** that reviewer runs through opencode with
   `claude-plugin/bin/backroom-kit-review`; a plain Claude name (`opus`,
   `sonnet`, `haiku`, `inherit`) runs as the `backroom-kit-reviewer` subagent
   on that model.
3. **Then** the report `docs/tasks/<slug>/review.md` has `## Spec`,
   `## Standards`, `## Break-it` sections kept separate, the test output (and
   e2e output if set up), each spec acceptance scenario mapped to evidence,
   and a last line `VERDICT: PASS` or `VERDICT: BLOCKING <n>`, and is
   committed. Review records the reviewed commit on a `Reviewed:` line.
4. **Then** a finding counts only if it is in the diff, shown to happen, and
   affects correctness, security, data or the spec. Code smells are minor.
   Break-it keeps only findings it proved by running something.
5. **Then** review never edits code under review.

### 6. Add e2e tests (P2, optional)

**Acceptance scenarios**

1. **Given** no `e2e:` line, **when** the owner runs `/backroom:e2e`, **then**
   the kit follows the `e2e-creation` skill (as in `docs/tasks/e2e-creation.md`)
   and ends by adding `e2e: <command>` under `## Tests`.
2. **Given** `/backroom:e2e <slug>`, **then** one e2e test per acceptance
   scenario of that spec is added and seen failing once.
3. **Given** `/backroom:e2e maintain`, **then** drift is fixed in the e2e
   files only; a broken app is reported, never hidden.
4. **Given** no `e2e:` line, **then** build and review skip e2e and say
   `e2e: not set up (run /backroom:e2e)`.

### 7. Ship a feature (P1)

**Acceptance scenarios**

1. **Given** a passing review where `git diff --name-only <Reviewed>..HEAD`
   lists nothing or only `docs/tasks/<slug>/review.md` (the report's own
   commit), a clean
   tree, a `feature/` branch, passing final tests, and a clean merge with
   `origin/dev`, **when** the owner runs `/backroom:ship <slug>`, **then** the
   kit pushes the branch with `git push -u origin <branch>` and opens (or
   reuses) the PR to `dev` with a conventional-commit title and a body with
   Summary, Evidence and Merge danger, then reports the PR URL and CI status,
   and stops.
2. **Given** any check above fails, **then** it says which and stops before
   pushing.
3. **Given** the owner's own message later asks to merge, **then** the kit
   checks the base is `dev`, the PR is mergeable and every check passed, and
   runs `gh pr merge <url> --merge` (never `--admin`, squash, rebase or
   `--delete-branch`), then reports the merge commit.

## Architecture

![Architecture](images/2026-12-20-claude-kit-architecture.drawio.svg)

New: seven command files and four skills in the plugin, two subagents
(`backroom-kit-builder`, `backroom-kit-reviewer`), two small scripts
(`backroom-kit-models` reads `## Models`; `backroom-kit-review` runs one
reviewer through opencode), and `install.sh` copying them into the plugin it
already assembles. Unchanged: the Telegram PM, developer and reviewer, the
board, `/backroom:pm`, `backroom-claude` and the push guard.

## Requirements

- **FR-001** The plugin source gets `claude-plugin/commands/<name>.md` for
  `init`, `design`, `plan`, `build`, `review`, `e2e`, `ship`; each has YAML
  frontmatter with a `description`.
- **FR-002** Skills `backroom-kit-design`, `backroom-kit-plan`,
  `backroom-kit-review` and `e2e-creation` live in
  `claude-plugin/skills/<name>/SKILL.md`; commands load them by name.
- **FR-003** `install.sh` (`assemble_marketplace`) copies every
  `claude-plugin/commands/*.md` into the plugin's `commands/`, beside the
  generated `pm.md`, and every `claude-plugin/skills/*` into its `skills/`,
  each marked `.installed-by-backroom`. Two sources with the same name stop
  the install with a clear message.
- **FR-004** `backroom-kit-models <repo> <role>` prints the model for `build`,
  `review-spec`, `review-standards` or `review-break-it` from `## Models` in
  `<repo>/AGENTS.md`; a missing file, section or line prints `inherit` and a
  note on stderr. Exit 2 on a bad role.
- **FR-005** `backroom-kit-review <worktree> <model> <prompt-file>` runs
  `opencode run --dir <worktree> -m <model>` (binary from `OPENCODE_BIN`,
  default `opencode`) with the prompt, prints the reviewer's report, and ends
  with exactly one line `VERDICT: PASS`, `VERDICT: BLOCKING <n>` or
  `VERDICT: FAILED <reason>`. A crash or a missing verdict line is
  `VERDICT: FAILED`. It prints `LOG: <path>` on stderr.
- **FR-006** Kit records live under `docs/tasks/<slug>/`: `spec.md`,
  `plan.md`, `review.md`, `need-review/`.
- **FR-007** Commands never push except `/backroom:ship` with
  `git push -u origin <feature branch>`, never force, never touch `main`, and
  merge only on the owner's explicit request in the session.
- **FR-008** README and `docs/usage.md` describe the kit commands and the
  `## Models` section.

## Failure handling

| Failure | Result |
|---|---|
| No test command found and the owner gives none | `init` writes `## Tests` with `none yet` and says build and review will only run e2e/proof commands |
| `feature/<slug>` already exists in `design` | stop and ask the owner |
| Builder deviates | need-review record, build stops, owner asked |
| A task fails twice | build stops, reports task and reason |
| opencode missing or model unknown | that reviewer's section says `VERDICT: FAILED`, review verdict is not PASS |
| Review fix round still blocking | build stops and reports; no second loop |
| Ship checks fail | ship says which, stops before pushing |
| Merge requested but a check failed or is pending | ship names the check and waits |

## Success criteria

- **SC-001** `bash tests/run.sh` prints `ALL PASSED` with the new tests.
- **SC-002** An install assembles a plugin with all seven kit commands and
  four kit skills, and `/backroom:pm` still works.
- **SC-003** A reviewer run with a fake opencode prints exactly one VERDICT
  line in every case: pass, blocking, crash, no verdict.

## Assumptions

- The kit's own e2e run (real `claude -p` on a sample repo) is owner-run, like
  `tests/check_install.sh`; agents do not run it.
- `gpt-6.2-sol` does not exist on this machine; `cliproxy/gpt-6.1-sol` is used
  until it does (owner agreed).
- Kit commands work in any repo where the plugin is installed; the push guard
  still only acts in registered Backroom projects.
- Commands are prompts for Claude Code; their behaviour is checked by reading
  them and by the owner's e2e run, while scripts and install are unit tested.

## Out of scope

- Changing the Telegram PM, developer, reviewer or board flow.
- Multi-model arena or swarm, overnight autopilot, CI babysitting.
- Promotion from `dev` to `main`.
