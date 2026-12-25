# Remove the PM from Claude Code: design

**Date:** 2026-12-24
**Status:** Draft, awaiting review

## Summary

Claude Code has two ways to build a feature: the PM session (`/backroom:pm`,
`backroom-claude`) with its own developer and reviewer subagents, and the
`/backroom:*` kit. The kit does the same work with its own builder and
reviewers. This change removes the PM session and the push guard, so the kit is
the only Backroom flow in Claude Code. The Telegram team does not change.

## User stories

### 1. Only the kit in Claude Code (P1)

The owner sees the kit's commands and no second, competing flow.

**Independent test:** install into an empty Hermes home and list the plugin's files.

**Acceptance scenarios**

1. **Given** no earlier install, **when** `install.sh --global` runs, **then**
   the plugin has the seven kit commands and the two kit subagents, and no
   `commands/pm.md`, `backroom-developer`, `backroom-reviewer`, `hooks/`,
   `backroom-project` or `backroom.conf`.
2. **Given** that install, **when** it finishes, **then** there is no
   `~/.local/bin/backroom-claude`.
3. **Given** a `claude` project, **when** its install finishes, **then** the
   summary points to `/backroom:init`, not to `backroom-claude`.

### 2. An upgrade cleans up (P1)

**Independent test:** put the old files in place, run the installer, list what is left.

**Acceptance scenarios**

1. **Given** an install that has the PM, **when** `install.sh` runs for a
   global install or for a `claude` or `both` project, **then** the launcher
   and the old session files are gone and the kit still works.
2. **Given** a `~/.local/bin/backroom-claude` that is not Backroom's, **when**
   the installer runs, **then** the file is left as it is and the installer says so.
3. **Given** an upgraded install, **when** the installer runs again, **then** it
   succeeds and changes nothing more.

### 3. The Telegram team is untouched (P1)

**Independent test:** the existing Hermes install and runner tests pass unchanged.

**Acceptance scenarios**

1. **Given** a `hermes` project, **when** the installer runs, **then** its
   profiles, board, skills and runners are the same as before. The only
   difference is that the plugin copy in the developer's profile loses the two
   old subagents, which its headless runs never start.
2. **Given** a developer model `claude-code/<model>`, **when** a task runs,
   **then** `run-claude.sh` works as before and still cannot push.

## Architecture

![Architecture](images/2026-12-24-remove-claude-pm-design-architecture.drawio.svg)

The two flows no longer overlap: Telegram uses the Hermes profiles, Claude Code
uses the kit. Gone are the PM session, its two subagents, the launcher and the
push guard. Nothing is new.

## Requirements

**Removed from the repo**

- **FR-001** The PM: `claude-plugin/pm.md` and `claude-plugin/commands-header.md`.
- **FR-002** Its subagents: `claude-plugin/agents/backroom-developer.md` and
  `claude-plugin/agents/backroom-reviewer.md`.
- **FR-003** The launcher: `bin/backroom-claude` (with `--open-pr`) and
  `claude/session-settings.json`.
- **FR-004** The push guard: `claude-plugin/hooks/` and
  `claude-plugin/bin/backroom-project`, which nothing else uses.

**Installer**

- **FR-005** The plugin is assembled without the files above and without
  `backroom.conf`. The installer no longer requires those files on the install
  ref, and no longer reserves the command name `pm`.
- **FR-006** When it sets up Claude Code, the installer deletes from
  `$HERMES_HOME/backroom/claude/`: `pm.md`, `session-settings.json`,
  `settings.json`, `superpowers-dir` and `backroom-home`. Only the launcher
  read them. `marketplace/` stays. Headless runs use their own copies in the
  developer's profile, which stay.
- **FR-007** It deletes `~/.local/bin/backroom-claude` only when the file holds
  a line that starts with `# Starts a Backroom Claude Code session`, as every
  version so far does. Otherwise it leaves the file and says so.
- **FR-008** `--target hermes|claude|both`, `--global`, the registry and the
  saved targets work as before. A `claude` install now means the kit only.
- **FR-009** The summary line of a `claude` project says
  `run /backroom:init in Claude Code to start`.
- **FR-010** The plugin and marketplace descriptions name the kit, not the PM,
  developer and reviewer.

**Kept**

- **FR-011** The kit's commands, skills, subagents and scripts are unchanged,
  as are the bundled `brainstorming` and `writing-plans` skills.
- **FR-012** `claude/settings.json` and `bin/run-claude.sh` stay for the
  Telegram developer, including the rule that denies `git push`.

**Tests and docs**

- **FR-013** `tests/test_backroom_claude.sh` and `tests/test_push_guard.sh` are
  removed, and checks of removed files leave the other tests. New install tests
  cover stories 1 and 2. `tests/check_install.sh` stops checking the removed
  files.
- **FR-014** `README.md`, `INSTALL.md`, `docs/setup.md`, `docs/usage.md`,
  `docs/architecture.md` and `CHANGELOG.md` describe the kit as the only Claude
  Code flow. `docs/setup.md` says branch protection is the only hard stop
  against a push to `main` or `dev`. Old specs, plans and decisions stay as
  history.

## Failure handling

| Failure | Result |
|---|---|
| The launcher file is not Backroom's | It is left alone, with a message; the install goes on |
| An old file is already gone | Nothing to do; the install goes on |
| An old file cannot be deleted | The installer stops with the error; running it again retries |
| An agent tries to push `main` or `dev` from Claude Code | Backroom no longer blocks it. The kit's instructions forbid it, and GitHub branch protection blocks it where it is on |

## Success criteria

- **SC-001** `bash tests/run.sh` prints `ALL PASSED`.
- **SC-002** Outside `docs/superpowers/`, `CHANGELOG.md`, the clean-up code,
  its tests and the upgrade note in `docs/setup.md`, nothing in the repo mentions `/backroom:pm`, `backroom-claude`,
  `backroom-project` or the push guard.
- **SC-003** After an upgrade, Claude Code offers no `/backroom:pm`.

## Assumptions

- Features half done in the Claude PM are finished or dropped before the
  upgrade. The kit reads `docs/tasks/<slug>/` and does not pick up PM specs.
- `backroom-claude` also turned permission prompts off. There is no
  replacement: the owner starts `claude` with their own settings.
- A Claude Code session that is open during the upgrade may keep the old
  command and guard until it is restarted.
- The installer still puts a `claude` project's checkout on `dev`, as today.

## Out of scope

- Any change to the Telegram PM, developer or reviewer.
- Moving the review models to `gpt-6.2-sol` (a separate change).
- Promotion from `dev` to `main` in the kit. The owner opens that pull request.
- Turning on branch protection on GitHub.
