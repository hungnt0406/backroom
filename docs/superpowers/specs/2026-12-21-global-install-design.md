# Global install (`install.sh --global`): design

**Date:** 2026-12-21
**Status:** Approved by the owner in chat, 2026-12-21

## Summary

Today the Backroom Claude Code plugin (the `/backroom:*` kit and
`/backroom:pm`) can only be installed together with a registered project,
through `--claude-scope none|user|repo`. This feature adds
`./install.sh --global`, which installs the plugin into Claude Code for the
user with no project, so the kit works in every repo on the machine. A project
path is then only for a repo install: `--project <path> --name <name>
--target claude|both` puts the plugin into that repo. `--claude-scope` is
removed.

## User stories

### 1. Install the kit for every repo (P1)

**Independent test:** in the `tests/test_install.sh` sandbox with a fake
`claude`, run `install.sh --global` with an empty registry and check the
`claude plugin` calls and the files written.

**Acceptance scenarios**

1. **Given** Claude Code is installed and logged in and no project is
   registered, **when** the owner runs `./install.sh --global`, **then** the
   installer builds the shared Claude Code files and the local marketplace
   (as a `claude` project install does today), runs
   `claude plugin marketplace add <marketplace> --scope user` (or
   `marketplace update backroom-local` if known) and
   `claude plugin install backroom@backroom-local --scope user` (or `update`
   if installed), from `$HOME`, writes `$HERMES_HOME/backroom/claude-global`,
   prints `Installed`, and registers no project.
2. **Given** `--global`, **then** it needs no Hermes, no opencode, no
   Telegram token or owner id, creates no profiles, board or bot, and does
   not change any repo.
3. **Given** `--global` with any other option, **then** the installer stops
   before changing anything: `--global takes no other option`.
4. **Given** Claude Code is missing or not logged in, **then** it stops with
   the existing `claude is not installed` / `claude is not logged in` lines.

### 2. Keep it up to date (P1)

**Acceptance scenarios**

1. **Given** a global install, **when** the owner runs `./install.sh` with no
   flags, **then** the global plugin is refreshed (marketplace update and
   plugin update at user scope), even when no project is registered.
2. **Given** no global install and no registered project, **then**
   `./install.sh` with no flags stops as today: `no projects installed`, and
   its action line also names `install.sh --global`.

### 3. Install into one repo (P1)

**Acceptance scenarios**

1. **Given** no global install, **when** the owner runs
   `./install.sh --project <path> --name <name> --target claude` (or `both`),
   **then** the plugin is installed at `local` scope from that repo, and
   `.claude/settings.local.json` is git-ignored as today's `repo` scope does.
2. **Given** a global install, **then** a `claude` or `both` project gets no
   repo install: the global plugin already serves every repo, and the
   installer says `plugin: global install covers <name>`.
3. **Given** `--claude-scope` with any value, **then** the installer stops
   before changing anything: `--claude-scope was removed`, action
   `Use install.sh --global for every repo, or --project <path> --name <name> --target claude for one repo`.

### 4. Existing installs keep working (P1)

**Acceptance scenarios**

1. **Given** `$HERMES_HOME/backroom/claude-scopes` has a `user` line for any
   project, **when** any install runs, **then** it writes
   `$HERMES_HOME/backroom/claude-global` (the machine is treated as globally
   installed) and the plugin keeps working with no new `claude plugin
   install`.
2. **Given** a `repo` or `none` line, **then** that project is treated as a
   repo install on the next run (`none` no longer exists).
3. **Then** after reading it, the installer deletes `claude-scopes`; nothing
   reads it afterwards.

### 5. Check the install (P2)

**Acceptance scenarios**

1. **Given** `claude-global` exists, **when** the owner runs
   `tests/check_install.sh`, **then** it checks the shared Claude Code files
   match the ref and `claude plugin list` shows `backroom@backroom-local`
   enabled at user scope, in a line starting `global:`. This works with no
   registered project.
2. **Given** a `claude` or `both` project and no global install, **then** it
   checks the plugin is enabled at local scope in that repo.

## Architecture

No change to the architecture. The installer gains a mode; the plugin, the
marketplace folder, the launcher and the push guard are unchanged.

## Requirements

- **FR-001** `install.sh --global` takes no other option; mode `global`.
- **FR-002** The global marker is the file `$HERMES_HOME/backroom/claude-global`
  (content `user`). Its presence means "installed globally".
- **FR-003** In mode `global` and in mode `all` with the marker present, the
  installer runs the Claude Code checks (installed, logged in, superpowers
  fork), `install_claude_shared` and `plugin_into user "$HOME"` once.
- **FR-004** Mode `all` with an empty registry and the marker present does
  not stop; it refreshes the global install only.
- **FR-005** A `claude` or `both` project gets `plugin_into local <repo>` and
  the `.git/info/exclude` entry when the marker is absent, and no plugin
  command when it is present.
- **FR-006** `--claude-scope` stops the installer as in story 3.3.
- **FR-007** Migration as in story 4, done before any other change.
- **FR-008** `tests/check_install.sh` as in story 5.
- **FR-009** `docs/setup.md`, `docs/usage.md`, `INSTALL.md`, `README.md` and
  `CHANGELOG.md` describe `--global` and repo installs and drop
  `--claude-scope`. The `--claude-scope` section in `docs/setup.md` is
  replaced, and its uninstall commands are kept (user scope for global,
  local scope for a repo).

## Failure handling

| Failure | Result |
|---|---|
| `--global` with other options | stop before any change: `--global takes no other option` |
| `--claude-scope` given | stop before any change: `--claude-scope was removed` |
| claude missing or logged out | existing stop lines |
| a `claude plugin` command fails | existing stop with its output; rerun retries |
| no registry and no global marker | `no projects installed`, action names `--global` |

## Success criteria

- **SC-001** `bash tests/run.sh` prints `ALL PASSED`, with new sandbox tests
  for every scenario above.
- **SC-002** On a machine with only Claude Code, one command makes the kit
  available in every repo.

## Assumptions

- A machine has at most one global install; `--global` again updates it.
- Hermes projects (`--target hermes`) are unchanged.
- Removing a global or repo plugin stays a manual `claude plugin uninstall`
  (documented), as today.

## Out of scope

- An uninstall option in `install.sh`.
- Any change to the kit commands, `/backroom:pm`, the push guard or the
  launcher.
