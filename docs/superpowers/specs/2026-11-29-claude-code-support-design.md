# Claude Code support: design

**Date:** 2026-11-29
**Status:** Approved 2026-11-29; story 3, story 5 and FR-007/FR-020 revised by owner decision 2026-11-30 (`docs/superpowers/need-review/2026-11-30-claude-target-checkout-on-dev.md`)

## Summary

Backroom runs only on Hermes, and its developer only codes through opencode.
This feature adds Claude Code in two ways. First, inside Hermes, Claude Code
becomes a second developer harness next to opencode, picked by the developer
model's name. Second, Backroom can run inside a Claude Code session with no
Hermes and no Telegram: the session is the PM, and the developer and reviewer
are Claude Code subagents. `install.sh` gets a `--target hermes|claude|both`
option so each project can be installed for either or both.

## User stories

### 1. A Hermes plan runs its code through Claude Code (P1)

The owner answers the mode and model question with
`Developer: claude-code/opus`. The Hermes developer runs every task of that
plan through Claude Code instead of opencode. The board, the reviewer and
the PM work exactly as they do now.

**Independent test:** run `bin/run-claude.sh` against a fake `claude` and
check the `OUTCOME:` line and the arguments passed; check the developer
SOUL picks the runner from the model prefix.

**Acceptance scenarios**

1. **Given** a task whose `developer_model:` is `claude-code/opus`, **when**
   the developer runs it, **then** it runs `run-claude.sh` with model `opus`,
   and acts on its `OUTCOME:` line as it does for opencode.
2. **Given** a task whose `developer_model:` has no `claude-code/` prefix,
   **when** the developer runs it, **then** it runs `run-opencode.sh` as today.
3. **Given** Claude Code prints `OUTCOME: DONE` and exits 0, **when** the
   runner finishes, **then** it prints `OUTCOME: DONE` on stdout.
4. **Given** Claude Code exits non-zero, **when** the runner finishes,
   **then** it prints `OUTCOME: FAILED claude exited with status <n>`, even if
   the log holds `OUTCOME: DONE`.
5. **Given** the log holds only an echo of the prompt's `<reason>`
   placeholder, **when** the runner finishes, **then** it prints
   `OUTCOME: FAILED no outcome line`.
6. **Given** any run, **when** the runner starts Claude Code, **then** it
   passes Backroom's `claude/settings.json`, bypass permission mode, the
   headless rules, the superpowers plugin and the Backroom skills, and skips
   the owner's own Claude Code settings and session history.

### 2. Claude Code runs under the same limits as opencode (P1)

Every Claude Code run Backroom starts, in Hermes or in a session, may not
push, use `sudo`, run `rm -rf /` or `rm -rf ~`, or read or write `~/.ssh` and
`~/.hermes`.

**Independent test:** a repo test checks that `claude/settings.json` denies
everything `opencode.json` denies.

**Acceptance scenarios**

1. **Given** `opencode.json` denies a command or folder, **when** the tests
   run, **then** they fail unless `claude/settings.json` denies the same.
2. **Given** a Claude Code run Backroom started, **when** it tries
   `git push`, **then** Claude Code refuses it.

### 3. Run Backroom inside a Claude Code session (P1)

The owner runs `backroom-claude <project repo>` and talks to the PM in the
Claude Code session. The PM asks the design questions, writes the spec and
plan on the feature branch, asks the mode and model question, then runs each
plan task through the `backroom-developer` subagent and has each one checked
by the `backroom-reviewer` subagent, then runs a final review.

**Independent test:** check the launcher's arguments with a fake `claude`;
doc checks check the PM, developer and reviewer files hold the rules listed
in the Requirements.

**Acceptance scenarios**

1. **Given** a registered project, **when** the owner runs
   `backroom-claude <repo>`, **then** `claude` starts in that repo with
   Backroom's plugin folder, the superpowers plugin and
   `claude/settings.json`, and nothing is written to `~/.claude` or the repo.
2. **Given** a path that is not a git repo, **when** the owner runs
   `backroom-claude <path>`, **then** it stops and says why, without
   starting `claude`.
2b. **Given** a repo whose checkout is not on `dev`, **when** the owner runs
   `backroom-claude <repo>`, **then** it stops without starting `claude` and
   says to run `git checkout dev`.
3. **Given** an approved spec and plan, **when** the PM runs a plan task,
   **then** the developer subagent works on `feature/<slug>` in its worktree,
   commits there, and ends with one `OUTCOME: DONE`, `DEVIATION <reason>` or
   `FAILED <reason>` line.
4. **Given** the developer ends with `FAILED`, **when** the PM sees it,
   **then** it runs the developer once more with the failure reason; a second
   failure stops the work and the PM tells the owner.
5. **Given** the developer ends with `DONE`, **when** the PM sees it, **then**
   it runs the reviewer, which ends with `OUTCOME: APPROVED`,
   `OUTCOME: CHANGES <findings>` or `OUTCOME: DEVIATION <reason>`.
6. **Given** the reviewer ends with `CHANGES` in round 1 or 2, **when** the PM
   sees it, **then** it runs the developer again with those findings word for
   word; in round 3 it stops and tells the owner.
7. **Given** either subagent ends with `DEVIATION`, **when** the PM sees it,
   **then** it writes a need-review record, tells the owner what departs from
   the spec, and waits.

### 4. The owner opens the pull request (P1)

After the final review approves, the PM writes the pull request's title and
body to a file outside the repo and asks the owner to run
`backroom-claude --open-pr <slug>`. That command pushes the feature branch and
opens the pull request to `dev`. No agent pushes.

**Independent test:** run `backroom-claude --open-pr` against a test repo with
a bare `origin` and a fake `gh`.

**Acceptance scenarios**

1. **Given** the worktree `.worktrees/feature/<slug>` is on `feature/<slug>`
   with no uncommitted files and the PR file exists, **when** the owner runs
   `backroom-claude --open-pr <slug>` in the repo, **then** it runs
   `git push origin feature/<slug>` and `gh pr create --base dev --head
   feature/<slug>` with the file's title and body, and prints the PR link.
2. **Given** the worktree is on another branch or has uncommitted files,
   **when** the owner runs it, **then** it stops before pushing and says why.
3. **Given** the slug would name `dev` or `main`, or holds `:`, a space or
   starts with `-`, **when** the owner runs it, **then** it stops before
   pushing.
4. **Given** any run, **when** it pushes, **then** the command has no
   `--force`, `--force-with-lease` or refspec other than `feature/<slug>`.
5. **Given** a pull request from `feature/<slug>` to `dev` is already open,
   **when** the owner runs it, **then** it pushes and prints that PR's link.

### 5. Install for Hermes, Claude Code or both (P1)

The owner runs `install.sh --project <path> --name <name> --target claude`
(or `hermes`, or `both`). A later `install.sh` with no flags keeps each
project's target.

**Independent test:** in a sandbox home, install one project for each target
and check what was set up; run `install.sh` with no flags and check every
target is kept.

**Acceptance scenarios**

1. **Given** `--target hermes` or no `--target` on a new project, **when**
   the installer runs, **then** it does exactly what it does today.
2. **Given** `--target claude`, **when** the installer runs, **then** it needs
   no Hermes, Telegram token or owner id; it checks `claude` is installed and
   logged in, sets up the superpowers fork, installs `backroom-claude` into
   `~/.local/bin`, puts the repo's checkout on `dev` and registers the
   project; it creates no Hermes profiles, board or bot.
2b. **Given** `--target claude` and a checkout that is not on `dev` and has
   uncommitted changes, **when** the installer runs, **then** it stops before
   changing anything, as the Hermes install does.
3. **Given** `--target both`, **when** the installer runs, **then** it does
   both installs.
4. **Given** projects installed with different targets, **when** the
   installer runs with no flags, **then** each project is updated for its own
   saved target.
5. **Given** a project already installed for `hermes`, **when** it is
   installed again with `--target both`, **then** its token, owner id and
   models are kept and the Claude Code side is added.
6. **Given** a Hermes project whose developer model starts with
   `claude-code/`, **when** the installer runs, **then** it checks `claude` is
   installed instead of checking `opencode models`, and installs
   `run-claude.sh` next to `run-opencode.sh`.
7. **Given** `--target` with any other value, **when** the installer runs,
   **then** it stops before changing anything.

### 6. Promotion in a Claude Code session (P2)

The owner says `promote` in the session. The PM opens the pull request from
`dev` to `main` as the Hermes PM does. On `merged` it fast-forwards `dev` and
`main`, and never runs `install.sh` or restarts a gateway.

**Independent test:** doc checks on the session PM file.

**Acceptance scenarios**

1. **Given** the owner's own message says `promote`, **when** the PM acts,
   **then** it follows steps 1 to 4 of the Hermes PM's promotion.
2. **Given** the owner says `merged`, **when** the PM acts, **then** it
   follows steps 5 and 6 and reports the new `main` commit, with no install
   and no restart.

## Architecture

![Architecture](images/2026-11-29-claude-code-support-architecture.drawio.svg)

New: `bin/run-claude.sh` (a second harness the Hermes developer can call),
`claude/settings.json` (the deny list for every Claude Code run),
`claude-plugin/` (the PM instructions and the `backroom-developer` and
`backroom-reviewer` subagents), `bin/backroom-claude` (starts a session, and
pushes and opens the PR with `--open-pr`), and the `--target` option with its
`backroom/targets` file. Unchanged: the Hermes PM and reviewer, the board, the
gateway, opencode, the registry format and the branch rules.

## Requirements

**Hermes developer harness**

- **FR-001** `bin/run-claude.sh <workdir> <model> <prompt-file>` must take the
  same arguments, print `LOG: <path>` on stderr, and print exactly one
  `OUTCOME:` line on stdout by the same rules as `run-opencode.sh`.
- **FR-002** It must run `claude -p` in `<workdir>` with `--model <model>`,
  `--permission-mode bypassPermissions`, `--settings <claude/settings.json>`,
  `--no-session-persistence`, the headless rules added to the system prompt,
  the superpowers plugin and the Backroom developer and shared skills, and
  setting sources that leave out the owner's `~/.claude` settings.
- **FR-003** The Claude Code binary must be overridable by `CLAUDE_BIN`, as
  `OPENCODE_BIN` is for opencode, so tests use a fake.
- **FR-004** The Hermes developer must run `run-claude.sh` with the model
  after the prefix when `developer_model:` starts with `claude-code/`, and
  `run-opencode.sh` otherwise. It must never start `claude` itself.

**Limits**

- **FR-005** `claude/settings.json` must deny `sudo`, `git push`,
  `rm -rf /*`, `rm -rf ~*`, and reading or editing `~/.ssh` and `~/.hermes`.
- **FR-006** A test must fail if `opencode.json` denies something
  `claude/settings.json` does not.

**Claude Code session**

- **FR-007** `bin/backroom-claude <repo>` must check the path is a git repo
  with a `dev` branch and that its checkout is on `dev`, then start `claude` in it with `--plugin-dir` for
  `claude-plugin/` and the superpowers fork, and
  `--settings claude/settings.json`. It must write nothing to `~/.claude` or
  the repo.
- **FR-008** The session PM file must hold the Hermes PM's rules for design
  questions, the feature branch and worktree, the spec, the plan, records,
  the mode and model question (asked in chat, no timer), deviations and
  promotion, with the board, Telegram, `[SILENT]` and install steps removed.
- **FR-009** The session PM must run plan tasks one at a time in plan order,
  in split mode one developer and review cycle per task, in single mode one
  for the whole plan, then a final review.
- **FR-010** `backroom-developer` must write the code itself, following the
  headless rules (TDD, the quality floor, decision records, commit on the
  current branch, never push, never switch branches), and end with one
  `OUTCOME:` line.
- **FR-011** `backroom-reviewer` must follow the Hermes reviewer's rules for
  rounds, findings and deviations, merge nothing and push nothing, and end
  with `OUTCOME: APPROVED`, `OUTCOME: CHANGES <findings>` or
  `OUTCOME: DEVIATION <reason>`.
- **FR-012** The PM must handle each `OUTCOME:` line as user story 3 says,
  record the base commit before a task's first developer run, and give the
  reviewer that base.
- **FR-013** The developer and reviewer models must be the ones from the mode
  and model question.

**Opening the pull request**

- **FR-014** After the final review approves, the session PM must write the
  title on the first line and the body after it to
  `${TMPDIR:-/tmp}/backroom-pr-<slug>.md`, then ask the owner to run
  `backroom-claude --open-pr <slug>` from the repo.
- **FR-015** `backroom-claude --open-pr <slug>` must check the slug, the
  worktree's branch and that it is clean, then run only
  `git push origin feature/<slug>` and `gh pr create --base dev`, as user
  story 4 says. It never forces and never pushes `dev` or `main`.

**Install**

- **FR-016** `install.sh` must take `--target hermes|claude|both`. A new
  project with no `--target` gets `hermes`.
- **FR-017** Each project's target must be saved in `backroom/targets` under
  the Hermes home, one `<name> <target>` line per project. A project with no
  line is `hermes`.
- **FR-018** `install.sh` with no flags must update each registered project
  for its saved target.
- **FR-019** The `claude` target must not need Hermes, a bot token or an owner
  id, and must not create profiles, a board or a bot.
- **FR-020** The `claude` target must check that `claude` is installed and
  logged in, set up the superpowers fork, install `backroom-claude` into
  `~/.local/bin`, put the repo's checkout on `dev` (refusing first, before
  any change, if it is not on `dev` and has uncommitted changes), and
  register the project.
- **FR-021** The `hermes` target must check `claude` instead of
  `opencode models` when the developer model starts with `claude-code/`, and
  always install `run-claude.sh` next to `run-opencode.sh`.
- **FR-022** `tests/check_install.sh` must check each project for its target.

**Checks before building**

- **FR-023** The plan's first task must check, on the owner's Claude Code,
  that the chosen flags keep `~/.claude/skills` out of a run, that deny rules
  hold under `bypassPermissions` and inside subagents, and that a subagent's
  model can be set for each plan. If one does not hold, the task stops with a
  need-review record.

## Failure handling

| Failure | Result |
|---|---|
| `claude` exits non-zero | `run-claude.sh` prints `OUTCOME: FAILED claude exited with status <n>` |
| No outcome line in the log | `OUTCOME: FAILED no outcome line` |
| A Hermes project's developer model is `claude-code/...` and `claude` is missing | `install.sh` stops and says to install Claude Code |
| `--target claude` and `claude` is not logged in | `install.sh` stops and says to run `claude auth login` |
| `--target` has another value | `install.sh` stops before changing anything |
| `backroom-claude` is given a path that is not a git repo | It stops without starting `claude` |
| `backroom-claude` is given a repo whose checkout is not on `dev` | It stops without starting `claude` and says to run `git checkout dev` |
| `--target claude` on a checkout that is not on `dev` and has uncommitted changes | `install.sh` stops before changing anything |
| `--open-pr` with a bad slug, wrong branch or uncommitted files | It stops before pushing and says why |
| `git push` or `gh pr create` fails | It prints the error and exits non-zero; nothing is retried |
| A session subagent tries `git push` | Claude Code denies it |
| The developer fails twice, or the reviewer rejects three times | The PM stops and tells the owner |
| A first-task check does not hold | The developer writes a need-review record and ends with `DEVIATION` |

## Success criteria

- **SC-001** A Hermes plan with a `claude-code/` developer model finishes on
  the board with no other change to the board, PM or reviewer.
- **SC-002** A feature can go from first question to an open pull request to
  `dev` in a Claude Code session, with no Hermes running.
- **SC-003** No agent pushes in either setup except the Hermes reviewer's
  existing final-review push.
- **SC-004** After this feature, `install.sh` with no flags changes nothing
  for projects installed before it.
- **SC-005** `bash tests/run.sh` prints `ALL PASSED`.

## Assumptions

- The target is kept in its own file, `backroom/targets`, not a third column
  in `backroom/projects`: repo paths can hold spaces, and the registry reads
  everything after the name as the path.
- The prefix is `claude-code/`; what follows (for example `opus`, `sonnet`
  or a full model id) is passed to `--model` unchanged.
- `--bare` is not used: it needs an API key, and the owner signs in with a
  claude.ai account.
- The Hermes `claude-code` skill stays installed; the developer SOUL tells the
  developer to use only the runner.
- In a session, the mode and model question waits for the owner, since the
  owner is in the session.
- In a session, the PM keeps worktrees, records and branch names exactly as in
  Hermes, so a feature can be started in one setup and read in the other.
- The session runs tasks one at a time, so there is no merge lock contention
  beyond what the Hermes PM already handles.
- Shared and developer skills from `profiles/` reach Claude Code through
  Backroom's plugin folder, the same skills opencode gets.

## Out of scope

- Running the Hermes PM or reviewer turns through Claude Code.
- Telegram, the board, run time limits or background work in a Claude Code
  session.
- Installing Backroom as a Claude Code plugin in `~/.claude`.
- Any agent pushing in a Claude Code session.
- Moving a feature that is half done from one setup to the other.
- Removing the Hermes `claude-code` skill.
