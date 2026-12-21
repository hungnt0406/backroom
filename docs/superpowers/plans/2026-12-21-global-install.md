Mode: single
Developer model: cliproxy/claude-opus-5-5
Reviewer model: gpt-6.1-sol

# Global Install Implementation Plan

> **For agentic workers:** Implement every task in order, in one run. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `./install.sh --global` installs the Backroom Claude Code plugin at user scope with no project; a `claude`/`both` project gets a repo (local scope) install only when there is no global install; `--claude-scope` is removed and old saved scopes are migrated.

**Architecture:** One new install mode `global` in `install.sh`, a marker file `$HERMES_HOME/backroom/claude-global` (content `user`), and a rewrite of `install_claude_scopes`. `tests/check_install.sh` reads the marker. No change to the plugin, marketplace layout, launcher or push guard.

**Tech Stack:** bash 3.2 (macOS), git, sed, grep, `claude plugin` CLI (faked in tests).

**Spec:** `docs/superpowers/specs/2026-12-21-global-install-design.md`

## Global Constraints

- Test command: `bash tests/run.sh` from the repo root must print `ALL PASSED`.
- Shell: bash, `set -uo pipefail`, macOS bash 3.2. No `jq`, no `python`. No new dependencies.
- Tests use the fake `claude` in `tests/test_install.sh` (`mkcstub`); never run real `claude` or `install.sh` for real.
- Never write into `~/.claude` or a repo's `.claude/` by hand; only `claude plugin ...` commands.
- Exact stop lines (cause, action):
  - `--global takes no other option` / `Run install.sh --global alone`
  - `--claude-scope was removed` / `Use install.sh --global for every repo, or --project <path> --name <name> --target claude for one repo`
  - `no projects installed` / `Install one with install.sh --project <path> --name <name>, or the Claude Code plugin for every repo with install.sh --global`
- Marker: `$HERMES_HOME/backroom/claude-global`, content `user`.
- Covered message: `plugin: global install covers <name>`.
- Hermes-only projects unchanged.

## File Structure

```
install.sh                 --global mode, marker, migration, plugin installs (Tasks 1-3)
tests/test_install.sh      replace the --claude-scope block with global/repo tests (Tasks 1-3)
tests/check_install.sh     global: line, repo-install check (Task 4)
docs/setup.md, docs/usage.md, INSTALL.md, README.md, CHANGELOG.md   (Task 5)
```

---

### Task 1: `--global` mode

**Files:** Modify `install.sh` (argument parsing ~line 54-81, mode checks ~178-210, main flow ~639); Test `tests/test_install.sh`.

- [x] **Step 1: Failing tests** (new block replacing the `# backroom-claude-auto-repo: --claude-scope ...` block; keep `scope_env`, `plist`, `mkcstub`):
  - `install.sh --global` with an empty `HERMES_HOME`: exit 0; `claude plugin marketplace add <H>/backroom/claude/marketplace --scope user` and `claude plugin install backroom@backroom-local --scope user` in the log, run from `$HOME` (cpwd log); `<H>/backroom/claude-global` contains `user`; no `<H>/backroom/projects`; no `<H>/profiles`; `<H>/backroom/claude/marketplace/backroom/commands/init.md` exists; output has `Installed`; nothing written in `~/.claude`.
  - `--global` again with `STUB_MKT_LIST=backroom-local` and `STUB_PLUGIN_LIST=$(plist user)`: `marketplace update backroom-local` and `plugin update backroom@backroom-local --scope user`, no `install`.
  - `--global --project x --name y` and `--global --migrate`: non-zero, `--global takes no other option`, no files under the home.
  - `--global` with claude not logged in: stops with `claude auth login`, no marker.
- [x] **Step 2:** tests fail.
- [x] **Step 3: Implement:** parse `--global` (sets `MODE=global`; any other option with it stops; `--migrate` check also rejects `--global`); in the mode `case`, `global)` sets `NEED_CLAUDE=1` and runs no project checks; main flow for `global`: write the marker, `install_claude_shared`, `plugin_into user "$HOME"`; summary prints `Installed` and a line `Claude Code plugin installed for every repo (/backroom:init to start)`. The Hermes steps do not run (`NEED_HERMES=0`).
- [x] **Step 4:** `bash tests/run.sh` prints `ALL PASSED`.
- [x] **Step 5: Commit** `feat: install.sh --global installs the Claude Code plugin for every repo`.

### Task 2: No-flags refresh and repo installs

**Files:** Modify `install.sh` (`install_claude_scopes`, mode `all`); Test `tests/test_install.sh`.

- [x] **Step 1: Failing tests:**
  - Marker present, empty registry, `install.sh` no flags: exit 0, user-scope marketplace/plugin commands run, no `no projects installed`.
  - No marker, empty registry, no flags: stops with the new `no projects installed` line (contains `install.sh --global`).
  - No marker: `--project repo-c --name cproj --target claude` runs `marketplace add ... --scope local` and `plugin install ... --scope local` from the repo, and `.claude/settings.local.json` is git-ignored (keep the existing check with a clean HOME).
  - Marker present: the same project install runs no `claude plugin install|update` with `--scope local`, prints `plugin: global install covers cproj`, and still refreshes user scope once.
  - Marker present and two `claude` projects, no flags: exactly one `plugin ... --scope user` install/update pair.
  - `--target hermes` project: no `claude plugin` command.
- [x] **Step 2:** tests fail.
- [x] **Step 3: Implement:** `install_claude_scopes` → if marker: `plugin_into user "$HOME"` once and a `did "plugin: global install covers <name>"` per `claude`/`both` project being worked on; else `plugin_into local <repo>` and the exclude entry for each such project. Mode `all`: `[ -n "$(reg_names)" ] || [ -f marker ] || stop ...`; marker sets `NEED_CLAUDE=1`.
- [x] **Step 4:** `bash tests/run.sh` prints `ALL PASSED`.
- [x] **Step 5: Commit** `feat: repo installs only without a global install; no-flags refreshes the global plugin`.

### Task 3: Remove `--claude-scope`, migrate saved scopes

**Files:** Modify `install.sh` (remove `CSCOPE`, `cs_get`, `cs_set`; add migration); Test `tests/test_install.sh`.

- [x] **Step 1: Failing tests:**
  - `--claude-scope user` (alone, and with `--project/--name/--target claude`): non-zero, `--claude-scope was removed`, no registry/marker change.
  - Home with `backroom/claude-scopes` = `cproj user` and the project registered as `claude`, no flags: marker written (`user`), `claude-scopes` deleted, user-scope update/install runs, no local-scope install.
  - Home with `claude-scopes` = `cproj repo` (or `none`): no marker, local-scope install for cproj, `claude-scopes` deleted.
  - Remove every old `--claude-scope` test; keep coverage of their behaviour through the new tests.
- [x] **Step 2:** tests fail.
- [x] **Step 3: Implement:** `--claude-scope` stops at parse time with the exact line. Migration runs right after argument checks pass and before any other change, in every mode except `migrate`: if `claude-scopes` exists and any line ends in ` user`, write the marker; then delete the file.
- [x] **Step 4:** `bash tests/run.sh` prints `ALL PASSED`.
- [x] **Step 5: Commit** `feat: remove --claude-scope; saved user scopes become the global install`.

### Task 4: `check_install.sh`

**Files:** Modify `tests/check_install.sh`.

- [x] **Step 1:** If the marker exists: lines starting `global:` check the shared Claude Code files match `$REF` (same checks `claude_project` does for settings, pm.md, backroom-claude) and `plugin_enabled "$HOME" user`. This runs even with an empty or missing registry (the registry loop must not fail on a missing file). For a `claude`/`both` project: with the marker, no plugin check for it; without, `plugin_enabled "$path" local`. Remove the `claude-scopes` read.
- [x] **Step 2:** `bash -n tests/check_install.sh` passes, and if `tests/test_check_install.sh` covers these paths, extend it with a fake `claude` for: marker + empty registry → `global:` lines present and `INSTALL OK`; no marker + claude project → local check.
- [x] **Step 3:** `bash tests/run.sh` prints `ALL PASSED`.
- [x] **Step 4: Commit** `feat: check_install.sh checks the global install`.

### Task 5: Docs

**Files:** Modify `docs/setup.md`, `docs/usage.md`, `INSTALL.md`, `README.md`, `CHANGELOG.md`.

- [x] **Step 1:** Replace the `--claude-scope none|user|repo` section in `docs/setup.md` with "Global or repo install": `./install.sh --global` (every repo, no project), `--project ... --target claude` (that repo only, when there is no global install), the marker file, migration of old scopes, and the uninstall commands (`--scope user` for global, `--scope local` in the repo). Update the file list (`claude-global` instead of `claude-scopes`). `docs/usage.md`: the kit section and the `/backroom:pm` section say `--global` or a repo install instead of `--claude-scope`. `INSTALL.md`: a line in section 3 for `--global`, and the `no projects installed` row names `--global`. `README.md`: the one-line global install. `CHANGELOG.md`: Unreleased entry (added `--global`; removed `--claude-scope`).
- [x] **Step 2:** `grep -rn -- '--claude-scope' README.md INSTALL.md docs/setup.md docs/usage.md` prints only lines that say it was removed. `bash tests/run.sh` prints `ALL PASSED`.
- [x] **Step 3: Commit** `docs: install.sh --global`.
