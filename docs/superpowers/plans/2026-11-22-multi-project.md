Mode: split
Developer model: cliproxy/claude-sonnet-5-5
Reviewer model: gpt-6.1-sol

# Multi-project Backroom Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make Backroom installable onto any GitHub repo, with one full team (bot, `pm-<name>`, `developer-<name>`, `reviewer-<name>`, board `<name>`) per project, and migrate the current team to the project `backroom`.

**Architecture:** `install.sh` gains `--project/--name` (install or update one project), no-flag mode (update every project in `$HERMES_HOME/backroom/projects`) and `--migrate` (one-time copy of the old `pm`/`developer`/`reviewer` to `-backroom`). The per-project parts of today's installer move into one function, `install_project <name> <repo>`; the shared parts (programs, skills source, opencode, gateway) run once. The three `SOUL.md` files stop naming fixed profiles and boards and derive them from `BACKROOM_PROJECT` (PM) or the task body's new `project:` line (developer, reviewer).

**Tech Stack:** bash 3.2, Markdown, git, gh, the Hermes CLI (stubbed in tests).

**Spec:** `docs/superpowers/specs/2026-11-22-multi-project-design.md`

## Global Constraints

- Shell: bash, `set -u` and `pipefail`, macOS bash 3.2 (no associative arrays, no `mapfile`, no `${var,,}`), no new dependencies.
- Test command: `bash tests/run.sh` must print `ALL PASSED`. Tests run in a sandbox `HERMES_HOME` with stub `hermes` and `opencode`; they never touch the real `~/.hermes`.
- Project name: 1 to 20 characters, `^[a-z][a-z0-9-]{0,19}$`; `pm`, `developer`, `reviewer` and `default` are refused.
- Registry: `$HERMES_HOME/backroom/projects`, one line per project, `<name> <absolute repo path>`, no secrets, never inside a repo.
- PM `.env` keys: `BACKROOM_PROJECT`, `BACKROOM_REPO` (project repo), `BACKROOM_HOME` (Backroom repo), `BACKROOM_OWNER_CHAT_ID`, `BACKROOM_DEVELOPER_MODEL`, `BACKROOM_REVIEWER_MODEL`, `HERMES_KANBAN_BOARD=<name>`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_ALLOWED_USERS`, `TELEGRAM_ALLOW_ALL_USERS=false`.
- Board limits on `default`: `max_in_progress_per_profile` 1, `max_in_progress` 2 × registered projects, `failure_limit` 2, `auto_decompose` false.
- The installer never pushes, never deletes a profile, never deletes a branch.
- Secrets never printed and never in the repo.
- This run is built under the current rules and the current profiles (`pm`, `developer`, `reviewer`). Agents in this run do not run `install.sh` against the real `~/.hermes`, do not run `--migrate`, do not push except the reviewer's final feature-branch push, and do not open PRs except the final review's PR to `dev`.

## File Structure

```
install.sh                       flags, registry, install_project, no-flag update, limits (Tasks 1-3)
bin/migrate.sh                   one-time migration, called by install.sh --migrate (Task 4)
profiles/pm/SOUL.md              project-aware names, template from BACKROOM_HOME, AGENTS.md rule,
                                 backroom-only reinstall, restart guard (Task 5)
profiles/developer/SOUL.md       project: line, developer-<project>/reviewer-<project>, runner path (Task 6)
profiles/reviewer/SOUL.md        project: line, profile names (Task 6)
tests/test_install.sh            installer behaviour (Tasks 1-3)
tests/test_migrate.sh            migration behaviour (Task 4)
tests/test_repo.sh               role-file rule checks (Tasks 5, 6)
tests/check_install.sh           checks every registered project (Task 7)
tests/test_check_install.sh      (Task 7)
README.md, INSTALL.md, AGENTS.md, CHANGELOG.md, docs/setup.md, docs/usage.md,
docs/architecture.md, docs/troubleshooting.md, tests/test_docs.sh  (Task 7)
```

## Parallelism

Split mode; tasks run one at a time in this order. Tasks 1 to 3 all edit `install.sh` and must be sequential. Task 4 depends on Task 1's registry helpers. Tasks 5 and 6 touch only role files and could run in parallel with 1 to 4, but the board runs them in order. Task 7 is last.

---

### Task 1: Installer flags, checks and registry

Covers FR-001, FR-002 (flag parsing only), FR-003, FR-009, FR-012; story 1 scenarios 3 and 4.

**Files:**
- Modify: `install.sh` (top of file, before Phase 1)
- Test: `tests/test_install.sh`

**Interfaces:**
- Produces, in `install.sh`:
  - `BACKROOM_HOME` = the Backroom repo (today's `REPO`; rename the variable to `HOME_REPO` internally and keep `REF`).
  - `REGISTRY="$H/backroom/projects"`.
  - `reg_path <name>` prints the repo path for a registered name, or nothing.
  - `reg_names` prints every registered name, one per line.
  - `reg_add <name> <abs path>` adds or replaces the line for `<name>`.
  - `check_project <name> <path>` runs every FR-003 check and calls `stop` on the first failure; on success it sets the global `P_PATH` to the absolute path and prints nothing. Call it in the current shell, never inside `$(...)` (owner decision, `docs/superpowers/need-review/2026-11-22-check-project-interface.md`).
  - Variables `MODE` (`one`, `all` or `migrate`), `P_NAME`, `P_PATH`.

- [ ] **Step 1: Write the failing tests** in `tests/test_install.sh`, new section `# multi-project: flags and checks`. In the sandbox, make a project repo with a GitHub-style origin that needs no network:

```bash
mkproj() { # mkproj <dir> <origin url>
  git init -q -b main "$1"; echo x > "$1/f"; git -C "$1" add -A; git_as -C "$1" commit -qm init
  git -C "$1" remote add origin "$2"
}
mkproj "$tmp/shop" "git@github.com:me/shop.git"
mkproj "$tmp/gitlab" "git@gitlab.com:me/x.git"
mkdir "$tmp/notgit"
```

  and assert, each run with the sandbox env the file already uses (`run_install` or the existing invocation pattern):
  - `--project "$tmp/shop"` alone → exit non-zero, stderr has `--project and --name go together`.
  - `--name Shop` → refused: `invalid project name`.
  - `--name pm` → refused: `reserved`.
  - `--project "$tmp/notgit" --name x` → `is not a git repo`, and `$H/profiles` was not created.
  - `--project "$tmp/gitlab" --name x` → `no github.com origin`.
  - no flags with an empty registry → `no projects installed`, and stderr says `install.sh --project <path> --name <name>`.
  - registry with `shop $tmp/shop` and a run `--project "$tmp/other" --name shop` → `already used by`.
  - a project whose PM `.env` holds the same `TELEGRAM_BOT_TOKEN` as the one given → `bot token is already used by project shop`; the token is not printed.
- [ ] **Step 2: Run** `bash tests/test_install.sh` and check the new lines FAIL.
- [ ] **Step 3: Implement.** Parse args with a `while [ $# -gt 0 ]; case` loop: `--project <p>`, `--name <n>`, `--migrate`, anything else → `stop "unknown option $1" "Run install.sh --project <path> --name <name>"`. Validate the name with `printf '%s' "$n" | grep -Eq '^[a-z][a-z0-9-]{0,19}$'`. GitHub check: `git -C "$p" remote get-url origin | grep -Eq '(^git@github\.com:|^https://github\.com/|^ssh://git@github\.com/)'`. `main` check: `git -C "$p" show-ref --verify --quiet refs/heads/main || git -C "$p" show-ref --verify --quiet refs/remotes/origin/main`. Token check: for each registered name, compare with `grep '^TELEGRAM_BOT_TOKEN=' "$H/profiles/pm-$n/.env"` without echoing. All checks run before `step "1/9 ..."`.
- [ ] **Step 4: Run** `bash tests/run.sh`; expect `ALL PASSED`. Old tests that call `install.sh` with no flags must now pass `--project "$tmp/repo-proj" --name backroom` (create that project with `mkproj` and a github origin); update them in this task.
- [ ] **Step 5: Commit** `git commit -am "feat: install.sh project flags, checks and registry"`.

### Task 2: Per-project install

Covers FR-004 to FR-008, FR-011; story 1 scenarios 1, 2, 5.

**Files:**
- Modify: `install.sh` (steps 1/9 to 6/9 become `install_project`)
- Test: `tests/test_install.sh`

**Interfaces:**
- Consumes: Task 1's `reg_*`, `check_project` (sets `P_PATH`; call it in the current shell, not in `$(...)`), `MODE`, `P_NAME`, `P_PATH`.
- Produces: `install_project <name> <abs repo>`, which creates or updates `pm-<name>`, `developer-<name>`, `reviewer-<name>`, board `<name>`, the project's `dev` branch, the PM `.env` keys from Global Constraints, and calls `reg_add`. The runner is written to `$H/profiles/developer-<name>/bin/run-opencode.sh`. `kept <name> <KEY>` reads from `$H/profiles/pm-<name>/.env`.

- [ ] **Step 1: Write the failing tests** (`# multi-project: install one`): after `--project "$tmp/shop" --name shop` with `TELEGRAM_BOT_TOKEN=tok-shop TELEGRAM_OWNER_ID=42`:
  - dirs `$H/profiles/pm-shop`, `developer-shop`, `reviewer-shop` exist, each `SOUL.md` equals `git show main:profiles/<role>/SOUL.md`.
  - `$H/profiles/pm-shop/.env` has `BACKROOM_PROJECT=shop`, `BACKROOM_REPO=$tmp/shop`, `BACKROOM_HOME=$tmp/repo`, `HERMES_KANBAN_BOARD=shop`, `BACKROOM_OWNER_CHAT_ID=42`, `TELEGRAM_ALLOWED_USERS=42`, `TELEGRAM_ALLOW_ALL_USERS=false`; mode 600.
  - stub log has `kanban boards create shop`, `kanban boards set-default-workdir shop $tmp/shop`, `-p reviewer-shop config set model.default`, and `-p pm-shop config set terminal.env_passthrough` whose list contains `BACKROOM_PROJECT` and `BACKROOM_HOME`.
  - `git -C "$tmp/shop" rev-parse --abbrev-ref HEAD` is `dev`; no `push` in any log.
  - registry is exactly `shop $tmp/shop`.
  - a second identical run: registry still one line, no second `boards create shop`.
  - a project with uncommitted changes on `main` → stop `uncommitted changes`, branch unchanged.
  - no profile named `pm`, `developer` or `reviewer` was created.
- [ ] **Step 2: Run** and see them fail.
- [ ] **Step 3: Implement.** Move steps 1/9 to 6/9 into `install_project`, replacing every literal `pm`, `developer`, `reviewer`, `backroom` with `pm-$name` etc. Board detection keeps the slug-first-column regex with `$name`. `dev`: if no local `dev`, `git branch dev origin/dev` when `refs/remotes/origin/dev` exists, else `git branch dev main`; checkout `dev` only if `git status --porcelain` is empty, else `stop`. Shared steps (skills source check, opencode exception, plugin, gateway) stay outside and run once. Models: `BACKROOM_DEVELOPER_MODEL` env, then `kept $name`, then the defaults.
- [ ] **Step 4: Run** `bash tests/run.sh`; `ALL PASSED`.
- [ ] **Step 5: Commit** `feat: install.sh installs one project's team`.

### Task 3: Update every project, board limits

Covers FR-002 (no-flag mode), FR-010; failure row "installer fails partway".

**Files:** Modify `install.sh`; Test `tests/test_install.sh`.

**Interfaces:**
- Consumes: `install_project`, `reg_names`, `reg_path`, `check_project` (sets `P_PATH`; call it directly, never inside `$(...)`). Each project's `creds`, `check_project` and `install_project` run together in one background subshell, `( ... ) &` then `wait $!`, so one failing project does not end the run (owner decision, `docs/superpowers/need-review/2026-11-22-update-all-subshell.md`).
- Produces: `apply_limits` (sets the four default-profile values). No-flag mode keeps each project's token, owner id and models from its own `pm-<name>/.env`.

- [ ] **Step 1: Failing tests** (`# multi-project: update all`): install `shop` and `blog` (different tokens), then run with no flags and no `TELEGRAM_*` env:
  - both PMs' `SOUL.md` rewritten (change the sandbox repo's `main` PM file first, then check).
  - each `.env` still has its own token.
  - stub log has `-p default config set kanban.max_in_progress 4` and `kanban.max_in_progress_per_profile 1` after two projects; `max_in_progress 2` after one.
  - make `blog`'s repo path vanish → exit non-zero, stderr names `blog`, and `shop` was still updated.
- [ ] **Step 2: Run**, see failures.
- [ ] **Step 3: Implement** the loop over `reg_names`, each project in its own background subshell as above; on a project failure record the name and continue. After the shared steps, print one `install.sh: project <name> failed. Fix it, then run install.sh again.` line per failed project and exit 1 (not `stop`). Call `apply_limits` after the projects. The end message lists every project and its board.
- [ ] **Step 4:** `bash tests/run.sh` → `ALL PASSED`.
- [ ] **Step 5: Commit** `feat: install.sh updates every registered project`.

### Task 4: Migration

Covers FR-021 to FR-027; story 3; failure rows for `--migrate`.

**Files:**
- Create: `bin/migrate.sh` (sourced by `install.sh` when `MODE=migrate`, so it shares `stop`, `set_env`, `reg_add`, `install_project`, `apply_limits`)
- Modify: `install.sh` (dispatch to it)
- Create: `tests/test_migrate.sh`

**Interfaces:**
- Consumes: Task 1-3 helpers. Hermes commands used (stubbed in tests): `hermes profile create pm-backroom --clone-from pm --no-alias` (and the same for developer/reviewer), `hermes kanban --board backroom list --json`, `hermes kanban --board backroom assign <id> <profile>`, `hermes kanban --board backroom notify-list --json`, `notify-subscribe`/`notify-unsubscribe`, `hermes -p default gateway restart`. Before writing, the developer checks each with `--help` on the real CLI; if a needed command or flag does not exist, stop with `OUTCOME: DEVIATION <which command>` instead of guessing.

- [ ] **Step 1: Failing tests** in `tests/test_migrate.sh` (copy the sandbox setup from `tests/test_install.sh`; the stub `hermes` handles `profile create ... --clone-from X` by `cp -R` of the profile dir, returns a fixed JSON task list for `kanban ... list --json`, and logs everything). Seed `$H/profiles/{pm,developer,reviewer}` with `SOUL.md`, `pm/.env` (`TELEGRAM_BOT_TOKEN=tok-old`, `BACKROOM_OWNER_CHAT_ID=42`, both models, `BACKROOM_REPO=$tmp/repo`), and `pm/memories/MEMORY.md`. Assert:
  - with `HERMES_PROFILE=pm` set → stops `run --migrate from a terminal`, nothing changed.
  - a running task in the stub list → stops `task t_1 is running`, nothing changed.
  - normal run: `pm-backroom/memories/MEMORY.md` exists; `pm-backroom/.env` has `TELEGRAM_BOT_TOKEN=tok-old`, `BACKROOM_PROJECT=backroom`, `BACKROOM_REPO` = `BACKROOM_HOME` = `$tmp/repo`; `pm/.env` has no `TELEGRAM_BOT_TOKEN` line; `pm`, `developer`, `reviewer` dirs still exist; log has `assign t_2 developer-backroom` and `assign t_3 reviewer-backroom` for the stub's open tasks; registry is `backroom $tmp/repo`; log has `gateway restart` as the last hermes call.
  - the token removal from `pm/.env` happens after every other change (check log order: the stub logs a marker when `set_env` runs — or check that a failure injected at `assign` leaves `pm/.env` with its token).
  - second run → `already migrated`, exit 0, no new log lines except the check.
  - rerun after a failure injected at `assign` finishes the migration.
  - the stub keys subscriptions by task, platform, chat and thread and keeps the existing owner on a second subscribe, as the real CLI does.
  - a failure injected at the `pm-backroom` `notify-subscribe`: the old subscription is restored (owner `pm`, same chat type and delivery mode), the run stops, the old `pm` keeps its token; a rerun moves the subscription and finishes.
  - a gateway restart that fails: exit 0, output has `hermes -p default gateway restart`.
  - chat history is not copied (documented; no test for sessions).
- [ ] **Step 2: Run** `bash tests/test_migrate.sh`, see failures.
- [ ] **Step 3: Implement** in this order: checks (agent env: `HERMES_PROFILE` or `HERMES_KANBAN_TASK` set; old profiles exist; finished = `pm-backroom` exists and old `pm/.env` has no `TELEGRAM_BOT_TOKEN` → exit 0 `already migrated`; no running task) → clone missing profiles with `--clone-all` → `install_project backroom "$HOME_REPO"` with token/owner/models read from old `pm/.env` (never printed) → reassign open tasks → move notify subscriptions (unsubscribe the old row, subscribe with `--notifier-profile pm-backroom`; if that fails, subscribe the old row again with `--notifier-profile pm` and stop) → `apply_limits` → remove `TELEGRAM_BOT_TOKEN` from `pm/.env` → `hermes -p default gateway restart` in the foreground; on failure print the command and still exit 0 → print how to delete the old profiles by hand (`hermes profile delete pm` etc.).
- [ ] **Step 4:** `bash tests/run.sh` → `ALL PASSED`.
- [ ] **Step 5: Commit** `feat: install.sh --migrate moves the team to project backroom`.

### Task 5: PM role file is project-aware

Covers FR-013 (PM), FR-014, FR-015, FR-016, FR-017, FR-018, FR-019, FR-020; stories 2, 4, 5.

**Files:** Modify `profiles/pm/SOUL.md`; Test `tests/test_repo.sh` (new `# multi-project: pm` section).

- [ ] **Step 1: Failing tests** (`has`/`lacks` helpers already exist):

```bash
has profiles/pm/SOUL.md '`BACKROOM_PROJECT`'
has profiles/pm/SOUL.md '--board "$BACKROOM_PROJECT"'
has profiles/pm/SOUL.md '--assignee "developer-$BACKROOM_PROJECT"'
has profiles/pm/SOUL.md 'assignee `reviewer-<project>`'
has profiles/pm/SOUL.md 'hermes -p "reviewer-$BACKROOM_PROJECT" config set model.default'
has profiles/pm/SOUL.md '--notifier-profile "pm-$BACKROOM_PROJECT"'
has profiles/pm/SOUL.md '$BACKROOM_HOME/templates/spec-template.md'
has profiles/pm/SOUL.md 'project: <value of BACKROOM_PROJECT>'
has profiles/pm/SOUL.md 'eight lines'
has profiles/pm/SOUL.md 'no `AGENTS.md` with a test command'
has profiles/pm/SOUL.md 'Only when `BACKROOM_PROJECT` is `backroom`'
has profiles/pm/SOUL.md 'bash "$BACKROOM_HOME/install.sh"'
has profiles/pm/SOUL.md 'running on any board in'
lacks profiles/pm/SOUL.md '--board backroom'
lacks profiles/pm/SOUL.md '--assignee developer '
lacks profiles/pm/SOUL.md 'hermes -p reviewer config'
lacks profiles/pm/SOUL.md '--notifier-profile pm '
lacks profiles/pm/SOUL.md 'bash "$BACKROOM_REPO/install.sh"'
```

- [ ] **Step 2: Run**, see failures.
- [ ] **Step 3: Edit the PM file:**
  - Intro: "the project repo is at `BACKROOM_REPO`; Backroom itself is at `BACKROOM_HOME`; your project is `BACKROOM_PROJECT`". The empty-variable check lists all six names.
  - Step 2 (spec): template path `$BACKROOM_HOME/templates/spec-template.md`.
  - Step 1 (design): new bullet — if the project has no `AGENTS.md` with a test command, ask for the test command as one design question and make adding `AGENTS.md` (format: a `## Tests` section with the command, plus the Branches, Conventions and Records sections copied from Backroom's `AGENTS.md`) the plan's first task.
  - Step 4, 5, 6: every command uses `--board "$BACKROOM_PROJECT"`, `--assignee "developer-$BACKROOM_PROJECT"`, `reviewer-<project>`, `--notifier-profile "pm-$BACKROOM_PROJECT"`; the body has eight lines with `project: <value of BACKROOM_PROJECT>` after `repo:`.
  - Promotion steps 1 to 6 unchanged for every project. Step 7 onward: "Only when `BACKROOM_PROJECT` is `backroom`": first list running tasks on every board in `$HERMES_HOME/backroom/projects` (`hermes kanban --board <name> list --status running`); if any, tell the owner which and stop (a later `merged` retries); else run `bash "$BACKROOM_HOME/install.sh"` with no flags and no token, schedule the restart, report. For other projects, reply with the new `main` commit and say no install is needed.
  - Restart log keeps the name `${TMPDIR:-/tmp}/backroom-restart.log`; the PM's `TMPDIR` is its own profile scratch folder, so after migration the file is under `~/.hermes/profiles/pm-backroom/cache/scratch/` (owner decision, `docs/superpowers/need-review/2026-11-22-pm-restart-log-name.md`).
- [ ] **Step 4:** `bash tests/run.sh` → `ALL PASSED`.
- [ ] **Step 5: Commit** `feat: pm role file works for any project`.

### Task 6: Developer and reviewer role files are project-aware

Covers FR-013 (developer, reviewer), FR-014.

**Files:** Modify `profiles/developer/SOUL.md`, `profiles/reviewer/SOUL.md`; Test `tests/test_repo.sh` (`# multi-project: workers`).

- [ ] **Step 1: Failing tests:**

```bash
has profiles/developer/SOUL.md 'project: <name>'
has profiles/developer/SOUL.md 'reviewer="reviewer-<project>"'
has profiles/developer/SOUL.md 'bash ~/.hermes/profiles/developer-<project>/bin/run-opencode.sh'
lacks profiles/developer/SOUL.md 'reviewer="reviewer")'
lacks profiles/developer/SOUL.md '~/.hermes/profiles/developer/bin'
lacks profiles/developer/SOUL.md 'the Backroom board'
has profiles/reviewer/SOUL.md 'project: <name>'
has profiles/reviewer/SOUL.md 'developer-<project>'
lacks profiles/reviewer/SOUL.md 'assignee developer '
```

- [ ] **Step 2: Run**, see failures.
- [ ] **Step 3: Edit.** Both files: the field list includes `project:`; "the Backroom board" becomes "your project's board"; any handback or reassignment names `developer-<project>` / `reviewer-<project>` built from the `project:` line; the runner path is `~/.hermes/profiles/developer-<project>/bin/run-opencode.sh`. If the `project:` line is missing, block with reason `task body has no project: line`.
- [ ] **Step 4:** `bash tests/run.sh` → `ALL PASSED`.
- [ ] **Step 5: Commit** `feat: developer and reviewer work for any project`.

### Task 7: Install checks and docs

Covers FR-028, FR-029 (`check_install.sh`).

**Files:** Modify `tests/check_install.sh`, `tests/test_check_install.sh`, `README.md`, `INSTALL.md`, `AGENTS.md`, `CHANGELOG.md`, `docs/setup.md`, `docs/usage.md`, `docs/architecture.md`, `docs/troubleshooting.md`, `tests/test_docs.sh`.

- [ ] **Step 1: Failing tests.** `tests/test_check_install.sh`: with a sandbox registry of two projects, `check_install.sh` checks `developer-<name>/bin/run-opencode.sh`, `reviewer-<name>` model and `pm-<name>` `.env` keys for each and names the project in each line. `tests/test_docs.sh`: README and `docs/setup.md` contain `install.sh --project` and `install.sh --migrate`; `docs/usage.md` contains `one bot per project`; `docs/architecture.md` contains `one gateway` and `max_in_progress_per_profile`; `docs/troubleshooting.md` contains `already used by` and `run --migrate from a terminal`; `CHANGELOG.md` has a `2.0` entry.
- [ ] **Step 2: Run**, see failures.
- [ ] **Step 3: Implement** `check_install.sh` as a loop over the registry. Docs: quick start shows installing a project and adding a second one (create a bot, run `--project/--name`, restart the gateway); a "Upgrading from 1.x" section in `docs/setup.md`: after merging this feature to `main`, the owner runs `./install.sh --migrate` from a terminal, then keeps using the same chat; `AGENTS.md` notes that `--migrate` is owner-only. `docs/troubleshooting.md` gives the restart log as `~/.hermes/profiles/pm-backroom/cache/scratch/backroom-restart.log`. Bump the README badge to 2.0.
- [ ] **Step 4:** `bash tests/run.sh` → `ALL PASSED`.
- [ ] **Step 5: Commit** `docs: multi-project install, migration and checks`.

### Task 8: Migration adds `project: backroom` to open legacy tasks

Covers FR-024 (body update) and story 3 scenario 2 end to end. Owner decision: `docs/superpowers/need-review/2026-11-22-migrate-adds-project-line.md`.

**Files:**
- Modify: `bin/migrate.sh` (step "migrate 3/6 move open tasks")
- Test: `tests/test_migrate.sh`

**Interfaces:**
- Consumes: the open-task rows `bin/migrate.sh` already reads from `hermes kanban --board backroom list --json`. Hermes commands (check each with `--help` on the real CLI before writing; if one is missing, stop with `OUTCOME: DEVIATION <which command>`): `hermes kanban --board backroom show <id> --json` to read the body, `hermes kanban --board backroom edit <id> --body <text>` to replace it.
- Produces: `add_project_line` — a function that reads a body on stdin and prints it with `project: backroom` inserted on the line after the first `repo:` line; prints the body unchanged if any line already starts with `project:` or there is no `repo:` line.

- [ ] **Step 1: Write the failing tests** in `tests/test_migrate.sh`. The stub `hermes` stores each task's body in a file under the sandbox, returns it from `show <id> --json` (as `{"task": {"id": ..., "body": ...}}`, like the real CLI), and writes it on `edit <id> --body`. Seed an open `developer` task and an open `reviewer` task with a real seven-line legacy body:

```
repo: <sandbox repo>
branch: feature/x
spec: docs/superpowers/specs/x.md
plan: docs/superpowers/plans/x.md
mode: split
plan_task: 1
developer_model: m

### Task 1: something
text that must survive
```

  Assert:
  - after migration both bodies have `project: backroom` as line 2, and every other line unchanged and in order.
  - a done task's body is unchanged.
  - a body that already has `project: shop` is unchanged.
  - a body with no `repo:` line is unchanged and the run says which task it skipped.
  - a rerun (after a failure injected at `assign`) leaves exactly one `project:` line in each body.
  - unit checks of `add_project_line` on the three cases above.
  - the migrated body satisfies the worker contract: `grep -c '^project: ' body` is 1 and it comes right after `repo:`.
- [ ] **Step 2: Run** `bash tests/test_migrate.sh`, see the new lines fail.
- [ ] **Step 3: Implement.** In "migrate 3/6", for each open task (not done/archived), before `assign`: read the body with `show --json` (parse with `python3 -c` as the file already does for JSON, or the existing parser), run it through `add_project_line`, and call `edit --body` only if it changed. A failed `show` or `edit` stops the run with one cause and one action, before the old `pm` loses its token. Never print the body.
- [ ] **Step 4: Run** `bash tests/run.sh`; expect `ALL PASSED`.
- [ ] **Step 5: Commit** `fix: migration adds project: backroom to open legacy tasks`.

## Self-review

- FR-001-003, 009, 012 → Task 1. FR-004-008, 011 → Task 2. FR-002 (all), 010 → Task 3. FR-021-027 → Task 4. FR-013-020 → Tasks 5, 6. FR-028, 029 → Task 7 (tests added in every task). FR-024 body update → Task 8 (added after final review).
- Rollout note: until the owner runs `--migrate`, the current `pm` cannot reinstall (no-flag mode with an empty registry stops with `no projects installed`). The PM tells the owner to run `./install.sh --migrate` when the promotion of this feature is merged.
