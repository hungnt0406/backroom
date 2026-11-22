# Multi-project Backroom: design

**Date:** 2026-11-22
**Status:** Approved; FR-022 to FR-027 revised by owner decision 2026-11-22 (`docs/superpowers/need-review/2026-11-22-migration-spec-departures.md`)

## Summary

Backroom today works on one repo: itself. This feature turns Backroom into a
tool that can be installed onto any git repo on GitHub. Each project gets a
full team of its own: a Telegram bot, `pm-<name>`, `developer-<name>` and
`reviewer-<name>` profiles with their own models, and a kanban board named
`<name>` pointed at the project's repo. The current team is migrated to the
same pattern as the project `backroom`. One Hermes gateway on the machine
serves every project's bot, because Hermes supports only one gateway per host.

## User stories

### 1. Install Backroom onto a new project (P1)

The owner creates a bot with @BotFather and runs the installer with the
project's path and a short name. A new team for that project starts answering
in the new bot's chat.

**Independent test:** In a sandbox `HERMES_HOME` with a throwaway git repo
that has a GitHub-style `origin` remote, run
`install.sh --project <path> --name demo` and check that the three `-demo`
profiles, the `demo` board and the project registry entry exist, with the
right repo, board, models and bot settings.

**Acceptance scenarios**

1. **Given** a git repo with an `origin` remote on github.com and a `main`
   branch, **when** the owner runs the installer with `--project` and
   `--name shop`, **then** profiles `pm-shop`, `developer-shop` and
   `reviewer-shop` exist, board `shop` exists with its default workdir set to
   the repo, the repo has a `dev` branch, and `shop` is in the registry.
2. **Given** the repo has no `dev` branch, **when** the installer runs,
   **then** it creates local `dev` from `main` and does not push.
3. **Given** the path is not a git repo, or has no github.com `origin`,
   **when** the installer runs, **then** it stops before changing anything
   and says why.
4. **Given** another project already uses the name or the bot token, **when**
   the installer runs, **then** it stops before changing anything.
5. **Given** the project is already installed, **when** the installer runs
   again with the same flags, **then** it updates that team and changes
   nothing else.

### 2. Each project works on its own, in its own chat (P1)

The owner messages a project's bot. That project's PM designs, plans and
creates tasks on that project's board only, and that project's developer and
reviewer do the work in that project's repo.

**Independent test:** With two projects installed in a sandbox, check that
each PM's environment names only its own repo, board, project and owner chat,
and that every role file refers to profiles and boards through the project
name, never a hard-coded `pm`, `developer`, `reviewer` or `backroom`.

**Acceptance scenarios**

1. **Given** projects `shop` and `blog` are installed, **when** the owner
   sends a request to the `shop` bot, **then** only board `shop` gets tasks,
   assigned to `developer-shop`, and the branch and worktree are in the
   `shop` repo.
2. **Given** a task on board `shop` asks for review, **then** it goes to
   `reviewer-shop`, never to another project's reviewer.
3. **Given** both projects have tasks ready, **then** each project runs up to
   one developer or reviewer task at a time and neither blocks the other.

### 3. Migrate the current team to the `backroom` project (P1)

The owner runs a one-time migration from a terminal. Afterwards the current
bot talks to `pm-backroom`, the `backroom` board is worked by
`developer-backroom` and `reviewer-backroom`, and the old profiles remain as
a backup.

**Independent test:** In a sandbox `HERMES_HOME` holding old-style `pm`,
`developer` and `reviewer` profiles and a `backroom` board with open tasks,
run the migration and check the new profiles, the copied memory and `.env`,
the reassigned tasks, and that the old profiles still exist with their bot
turned off.

**Acceptance scenarios**

1. **Given** the old team exists, **when** the owner runs the migration,
   **then** `pm-backroom`, `developer-backroom` and `reviewer-backroom` exist,
   `pm-backroom` has the old PM's memory, bot token, owner id and models, and
   the registry lists `backroom` with the Backroom repo.
2. **Given** the `backroom` board has open tasks assigned to `developer` or
   `reviewer`, **when** the migration runs, **then** they are reassigned to
   `developer-backroom` or `reviewer-backroom`.
3. **Given** the migration finished, **then** the old `pm` profile no longer
   connects to Telegram, and no old profile was deleted.
4. **Given** the migration already ran, **when** it runs again, **then** it
   changes nothing and says so.
5. **Given** any task on the `backroom` board is running, **when** the
   migration starts, **then** it stops before changing anything.

### 4. Promote any project; reinstall only from Backroom (P2)

`promote` and `merged` work in every project's chat. Only the `backroom`
project's PM reinstalls Backroom, which updates every project's team.

**Independent test:** Read the PM role file and check that the promotion
steps open the PR in the project repo for every project, and that the
install and restart steps run only when `BACKROOM_PROJECT` is `backroom`.

**Acceptance scenarios**

1. **Given** the owner says `promote` in the `shop` chat, **then** `pm-shop`
   opens a `dev` to `main` PR in the `shop` repo.
2. **Given** the owner says `merged` in the `shop` chat and the PR is merged,
   **then** `pm-shop` fast-forwards local `main` and `dev` and does not run
   the installer or restart the gateway.
3. **Given** the owner says `merged` in the `backroom` chat, **then**
   `pm-backroom` fast-forwards, runs the installer with no project flags
   (updating every registered project), and schedules the gateway restart.
4. **Given** a task is running on any board, **when** `pm-backroom` would
   schedule the restart, **then** it does not, tells the owner which tasks
   are running, and restarts only after the owner says `merged` again once
   they are done.

### 5. A new project with no AGENTS.md (P2)

**Independent test:** Read the PM role file and check the first-request rule.

**Acceptance scenarios**

1. **Given** the project repo has no `AGENTS.md`, or one without a test
   command, **when** the owner sends the first request, **then** the PM asks
   for the test command as one design question, and the plan's first task
   adds an `AGENTS.md` with it, so it reaches `dev` through that feature's PR.

## Requirements

### Installer

- **FR-001** `install.sh` takes `--project <absolute or relative path>` and
  `--name <name>`. A name is 1 to 20 characters of lowercase letters, digits
  and `-`, starting with a letter.
- **FR-002** With both flags, the installer installs or updates that one
  project. With neither, it updates every project in the registry, keeping
  each project's stored bot token, owner id and models. With only one of the
  two flags, it stops with a usage message.
- **FR-003** Before any change, the installer checks: the path is a git repo;
  its `origin` remote is on github.com; a `main` branch exists locally or on
  `origin`; the name and the bot token are not used by another registered
  project; and, for a new project, `TELEGRAM_BOT_TOKEN` and
  `TELEGRAM_OWNER_ID` are set. Any failed check stops the installer with one
  cause and one action, as today.
- **FR-004** For a project, the installer creates or updates profiles
  `pm-<name>`, `developer-<name>` and `reviewer-<name>`, writing each one's
  `SOUL.md` from Backroom's `main`, as today.
- **FR-005** It creates board `<name>` if missing and sets its default workdir
  to the project repo.
- **FR-006** If the project repo has no local `dev`, it creates one from
  `origin/dev` if that exists, else from `main`. It never pushes. If the
  checkout is not on `dev`, it checks out `dev` only when the working tree is
  clean, and otherwise stops.
- **FR-007** The PM's `.env` gets `BACKROOM_PROJECT=<name>`,
  `BACKROOM_REPO=<project repo>`, `BACKROOM_HOME=<Backroom repo>`,
  `BACKROOM_OWNER_CHAT_ID`, `BACKROOM_DEVELOPER_MODEL`,
  `BACKROOM_REVIEWER_MODEL`, `HERMES_KANBAN_BOARD=<name>`, and the Telegram
  settings, as today. `terminal.env_passthrough` lists the new names too.
- **FR-008** Models are per project: a value given now wins, then the one that
  project's PM already has, then the current defaults.
- **FR-009** The registry is one file, `$HERMES_HOME/backroom/projects`, one
  line per project: `<name> <absolute repo path>`. It holds no secrets and is
  never written inside a repo.
- **FR-010** Board limits on the default profile become:
  `max_in_progress_per_profile` 1 and `max_in_progress` 2 × the number of
  registered projects. `failure_limit` 2 and `auto_decompose` false stay.
- **FR-011** The PM skills, opencode headless exception, superpowers plugin
  and gateway steps stay shared and run once per installer run.
- **FR-012** The installer refuses `--name` values `pm`, `developer`,
  `reviewer` and `default`, and refuses a run with no flags when the
  registry is empty, telling the owner to install a project first.

### Role files

- **FR-013** No role file hard-codes a profile name or board. The PM uses
  `$BACKROOM_PROJECT` to build `developer-<project>`, `reviewer-<project>`,
  `pm-<project>` and `--board <project>`. The developer and reviewer files
  refer to the board and profiles from the task's own board and the `repo:`
  line of the task body.
- **FR-014** The task body gains an eighth line, `project: <name>`, after
  `repo:`.
- **FR-015** The PM reads the spec template from
  `$BACKROOM_HOME/templates/spec-template.md`, not from the project repo.
- **FR-016** Specs, plans and decision records still go in the project repo
  under `docs/superpowers/`, on the feature branch.
- **FR-017** If the project repo has no `AGENTS.md` with a test command, the
  PM asks for the test command during design and puts adding `AGENTS.md` as
  the first plan task. The developer and reviewer use the test command from
  `AGENTS.md` as today.
- **FR-018** Promotion (open the `dev` to `main` PR, then on `merged` check
  the PR and fast-forward) works for every project in its own repo.
- **FR-019** Only when `BACKROOM_PROJECT` is `backroom` does the PM, after
  `merged`, run `install.sh` with no project flags and schedule the gateway
  restart. The installer is run from `$BACKROOM_HOME`.
- **FR-020** Before scheduling the restart, `pm-backroom` lists running tasks
  on every registered board. If any is running, it does not restart and tells
  the owner which; a later `merged` from the owner retries the install check
  and the restart.

### Migration

- **FR-021** `install.sh --migrate` migrates the old single-project install.
  It runs only from a terminal (it stops if `HERMES_PROFILE` or the Hermes
  agent environment says it is running inside an agent), because it replaces
  the profile the PM runs in.
- **FR-022** Checks before any change: old `pm`, `developer` and `reviewer`
  exist; the migration is not already finished (FR-027); no task on board
  `backroom` is running.
- **FR-023** It copies each old profile to its `-backroom` name with Hermes'
  own profile copy (`hermes profile create --clone-all --clone-from`),
  including `.env`, memories, config and skills, then rewrites `SOUL.md` from
  `main` and the new `.env` keys. Chat history (sessions) is not copied; the
  old `pm` keeps it as a backup.
- **FR-024** It adds `project: backroom` after the `repo:` line of every open
  task on board `backroom` whose body has no `project:` line (never twice, the
  rest of the body unchanged). It reassigns every open task on board `backroom` from
  `developer` to `developer-backroom` and from `reviewer` to
  `reviewer-backroom`, and moves the PM's notify subscriptions to
  `pm-backroom`. Hermes keys a subscription by task, platform, chat and
  thread, not by owner profile, so each one is moved by removing the old row
  and then adding it with `--notifier-profile pm-backroom`. If adding fails,
  the migration adds the old row back (same chat, thread, chat type, delivery
  mode, `--notifier-profile pm`) and stops; a rerun finishes the move. Only a
  kill between the two commands can lose a subscription.
- **FR-025** It turns off Telegram on the old `pm` (removes the bot token from
  its `.env`, keeping a copy in `pm-backroom`) so two profiles never poll the
  same bot. It deletes no profile.
- **FR-026** It registers `backroom` with the Backroom repo, applies the board
  limits, then runs `hermes -p default gateway restart` in the foreground,
  where Hermes may ask y/N. If the owner says no or the restart fails, the
  migration still finishes (exit 0) and prints the restart command. It prints
  how to remove the old profiles by hand once the owner is happy.
- **FR-027** The migration is finished when `pm-backroom` exists and the old
  `pm` has no `TELEGRAM_BOT_TOKEN`. A `--migrate` run then changes nothing and
  says `already migrated`. If `pm-backroom` exists but the old `pm` still has
  the token, the run finishes the partial migration, skipping profiles already
  copied.

### Documentation and tests

- **FR-028** `README.md`, `INSTALL.md`, `docs/setup.md`, `docs/usage.md`,
  `docs/architecture.md` and `docs/troubleshooting.md` describe the
  multi-project install, the migration, one bot per project and the shared
  gateway.
- **FR-029** `tests/run.sh` covers FR-001 to FR-027 in a sandbox
  `HERMES_HOME` with stub `hermes` and `opencode` commands, and still prints
  `ALL PASSED`. `tests/check_install.sh` checks every registered project.

## Failure handling

| Failure | Result |
|---|---|
| `--project` is not a git repo, or has no github.com `origin` | Stop before any change; say which. |
| Name or bot token used by another project | Stop before any change; name the other project. |
| Project checkout has uncommitted changes and is not on `dev` | Stop; ask the owner to commit or stash. |
| Installer fails partway for one project | Stop at that step, as today; rerun is safe. With no flags, earlier projects stay updated and the failing project is named. |
| `--migrate` run from inside an agent | Stop; tell the owner to run it in a terminal. |
| `--migrate` while a `backroom` task runs | Stop before any change. |
| `--migrate` fails after copying profiles | Stop; the old `pm` still has its bot token until the last step, so the current bot keeps working. Rerun after fixing. |
| A PM finds `BACKROOM_PROJECT` empty | Tell the owner to run `install.sh` again, and stop. |
| Restart wanted while tasks run | No restart; tell the owner which tasks. |

## Success criteria

- **SC-001** A second project can be installed in one installer run plus
  creating one bot, with no manual edits to Hermes files.
- **SC-002** Tasks of one project never appear on another project's board or
  run in another project's repo.
- **SC-003** After migration the owner keeps chatting in the same Telegram
  chat, with the PM's memory intact and no task lost.
- **SC-004** A failed install or migration leaves the current bot working.
- **SC-005** `bash tests/run.sh` prints `ALL PASSED`.

## Assumptions

- Hermes runs one gateway per host that serves every profile
  (`hermes gateway migrate` says per-profile gateways are no longer
  supported). Each profile's `.env` gives it its own bot.
- Boards are isolated by Hermes (own DB, workspaces and dispatcher loop);
  `max_in_progress_per_profile` exists on the default profile.
- The project name is also the board slug and the profile suffix.
- The spec template, role files, `install.sh` and `bin/run-opencode.sh` live
  only in the Backroom repo; projects get nothing copied in.
- Every project uses the same superpowers fork and opencode setup.
- The developer and reviewer of every project follow the same role files;
  only their names, models and repo differ.
- The `backroom` project keeps its current bot and chat.
- Old profiles are removed by the owner, by hand, when they choose.

## Out of scope

- One bot for several projects.
- Uninstalling a project (removing its profiles and board).
- Projects hosted anywhere but GitHub.
- Per-project gateways.
- Different role files per project.
