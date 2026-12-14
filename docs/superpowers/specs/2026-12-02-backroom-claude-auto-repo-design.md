# Backroom in plain Claude Code (/backroom:pm) and launcher without a path: design

**Date:** 2026-12-02
**Status:** Draft, awaiting review

## Summary

Today a Backroom Claude Code session only starts with
`backroom-claude <repo>`. This feature does three things. `backroom-claude`
with no path uses the repo you are in. The Backroom plugin gets a
`/backroom:pm` command, and `install.sh` can install the plugin into Claude
Code for your whole account or for one repo, so the PM starts from any plain
`claude` session. And in a session, a push of a feature branch in one of a
few exact forms now runs instead of being blocked; force pushes, deletions,
pushes to `main` or `dev` and every other push form stay blocked.

## User stories

### 1. Start the launcher from inside the repo (P1)

**Independent test:** run `backroom-claude` with no argument from the repo,
from a subfolder and from a feature worktree, with a fake `claude`.

**Acceptance scenarios**

1. **Given** the shell is in a registered repo or any subfolder of it, **when**
   the owner runs `backroom-claude`, **then** the session starts in that repo's
   top folder, as `backroom-claude <repo>` does.
2. **Given** the shell is in `<repo>/.worktrees/feature/<slug>`, **when** the
   owner runs `backroom-claude`, **then** the session starts in `<repo>`, the
   main checkout.
3. **Given** the shell is not in a git repo, **when** the owner runs
   `backroom-claude`, **then** it says so, names `backroom-claude <repo>`, and
   does not start `claude`.
4. **Given** a path, **when** the owner runs `backroom-claude <repo>`, **then**
   it behaves as today. `backroom-claude --open-pr <slug>` is unchanged.

### 2. Start the PM from plain Claude Code (P1)

**Independent test:** install with `--claude-scope user` against a test Claude
config folder (`CLAUDE_CONFIG_DIR`), then run `claude -p "/backroom:pm"` in a
registered repo and in an unregistered one.

**Acceptance scenarios**

1. **Given** the plugin is installed and the session is in a registered
   `claude` or `both` project, **when** the owner types `/backroom:pm`,
   **then** the session follows the session PM's instructions for that project
   (text typed after the command is the owner's first request).
2. **Given** the session is in a repo that is not a registered `claude` or
   `both` project, **when** the owner types `/backroom:pm`, **then** it says
   the repo is not a Backroom project, names the `install.sh` command, and does
   nothing else.
3. **Given** the plugin is installed, **when** a session starts, **then** the
   `backroom-developer` and `backroom-reviewer` subagents and the skills the PM
   and the subagents name are available, without the superpowers plugin being
   installed.
4. **Given** `/backroom:pm` runs under the owner's own permission settings,
   **when** the PM runs a command, **then** Claude Code asks as it normally
   would. Nothing in the plugin turns permission prompts off, with one
   exception the owner approved: the command's own read-only project check
   (`backroom-project`) runs without a prompt (FR-004).

### 3. Install the plugin for the account or for one repo (P1)

**Independent test:** run `install.sh` with each scope in the sandbox, with a
fake `claude` that logs its arguments.

**Acceptance scenarios**

1. **Given** `--target claude` or `both` and `--claude-scope user`, **when**
   `install.sh` runs, **then** it adds Backroom's local marketplace and
   installs `backroom@backroom-local` with `--scope user`, using `claude
   plugin` commands, and writes nothing into `~/.claude` itself.
2. **Given** `--claude-scope repo`, **when** `install.sh` runs, **then** it
   runs the same commands with `--scope local` from the project repo, and the
   repo's `.claude/settings.local.json` is ignored by git (if `git check-ignore`
   says it is not, the installer adds it to `.git/info/exclude`). No file is
   added to the repo's commits.
3. **Given** `--claude-scope none`, or no `--claude-scope` for a new project,
   **when** `install.sh` runs, **then** no `claude plugin` command runs, as
   today.
4. **Given** a project's scope was saved, **when** `install.sh` runs with no
   flags, **then** it updates the plugin in the same scope (marketplace update,
   then plugin update) and the session files as today.
5. **Given** `--claude-scope` with a `hermes` target, or a value other than
   `none`, `user` or `repo`, **when** `install.sh` runs, **then** it stops
   before changing anything.

### 4. Feature-branch pushes run; dangerous pushes stay blocked (P1)

**Independent test:** feed the guard hook JSON inputs for each case and check
its output, including the hook run through `/bin/sh` from a plugin path with a
space, as Claude Code runs it.

**Acceptance scenarios**

1. **Given** a session in a registered `claude` or `both` project (launcher or
   `/backroom:pm`), **when** a push of a feature branch in one of the allowed
   forms of scenario 2c is about to run, **then** the guard gives no decision,
   so Claude Code's normal rules apply: in the launcher it runs with no
   prompt; in plain `claude` the owner's own permission settings decide, as
   story 2 scenario 4 says (owner decision, `docs/superpowers/need-review/2026-12-02-feature-push-without-prompt.md`).
2. **Given** the same, **when** the push has `--force`, `-f`,
   `--force-with-lease`, `--force-if-includes`, `--mirror`, `--all`,
   `--delete`, `-d`, a refspec starting with `+` or `:`, or targets `main` or
   `dev` (a refspec `main`, `dev`, `<x>:main`, `<x>:dev`,
   `refs/heads/main|dev`, or no refspec while the current branch is `main` or
   `dev`), **then** it is denied, with the reason shown.
2b. **Given** the same, **when** the guard cannot be sure which repo, folder or
   branch the push acts on (the push sets the git directory with `-C`,
   `--git-dir`, `--work-tree`, `GIT_DIR=` or `GIT_WORK_TREE=`; or the command
   holds `$(`, a backtick, `eval`, `bash -c`, `sh -c` or `xargs`), **then** it
   is denied, with a reason that says to run a plain `git push` from the
   project folder instead. A plain `git push` or `git push -u origin
   feature/<slug>` from the session's folder is still allowed.
2c. **Given** the same, **when** a command holds a push (a `git` command with a
   `push` subcommand other than `git stash push`, or `backroom-claude
   --open-pr`), **then** the guard allows it only if the whole command is exactly
   one of these safe forms, and denies everything else, with a reason that
   lists the safe forms (owner decision,
   `docs/superpowers/need-review/2026-12-02-push-guard-allowlist.md`):
   - `git push -u origin <branch>`, `git push --set-upstream origin <branch>`
     or `git push origin <branch>`, where `<branch>` is plain text (letters,
     digits, `.`, `_`, `/`, `-`, starting with a letter or digit), is not
     `main`, `dev` or `HEAD`, does not start with `refs/`, and the repo has no
     `remote.origin.push` or `remote.origin.mirror` setting;
   - `backroom-claude --open-pr <slug>`, with `<slug>` as `--open-pr` accepts
     it and not `main` or `dev`.

   A command with anything else (a variable, a quote, `;`, `&&`, `|`, a line
   continuation, a branch switch before the push, an extra option) is denied.
   This replaces the deny lists of scenarios 2 and 2b as the rule; their cases
   stay denied. A bare `git push` is denied too, because git settings
   (`branch.<name>.pushRemote`, `remote.pushDefault`, a remote's `push`
   setting) can send it to another remote and branch; the reason says to name
   the branch (`docs/superpowers/need-review/2026-12-02-push-guard-no-bare-push.md`).
2d. **Given** the same, **when** a command spells `git` or `push` with quotes
   or backslashes (`git pu""sh origin HEAD:main`, `git p'u'sh origin HEAD:dev`,
   `g\it push`), **then** it is treated as a push and denied: the guard removes
   quotes and backslashes before it looks for a push, and only the exact
   unquoted allowed forms are allowed. A command that only mentions the word `push`
   through the shell (for example `grep push file`) is denied too; agents use
   the Grep and Read tools for that (owner decision,
   `docs/superpowers/need-review/2026-12-02-push-guard-scope-and-branch-protection.md`).
3. **Given** a repo that is not a registered `claude` or `both` project,
   **when** any command runs, **then** the hook does nothing.
4. **Given** a headless run (the Hermes developer's `run-claude.sh`), **when**
   a push is tried, **then** it is still denied, as today.

## Architecture

![Architecture](images/2026-12-02-backroom-claude-auto-repo-architecture.drawio.svg)

New: the plugin's `/backroom:pm` command, its push guard hook and a small
`backroom-project` script both use, a local marketplace folder that
`install.sh` builds, the `--claude-scope` option and its saved scopes, and a
session settings file without the `git push` deny. Changed: `backroom-claude`
works out the repo when given no path. Unchanged: the Hermes side,
`run-claude.sh` and its deny list, the subagents, `--open-pr`, and the
registry and targets files.

How the guard hook decides, for every Bash command in a session that has the
plugin:

![Push guard](images/2026-12-02-backroom-claude-auto-repo-push-guard.drawio.svg)

## Requirements

**Launcher**

- **FR-001** `backroom-claude` with no argument uses the main checkout of the
  git repo the shell is in: the parent of
  `git rev-parse --path-format=absolute --git-common-dir`. Outside a git repo it
  stops with exit 1 and a message naming `backroom-claude <repo>`. Every other
  check of `start_session` is unchanged.
- **FR-002** The launcher passes `--settings` a new session settings file,
  `$HERMES_HOME/backroom/claude/session-settings.json`, installed from a new
  `claude/session-settings.json`: the deny list of `claude/settings.json`
  without `Bash(git push*)`. `claude/settings.json` itself is unchanged and is
  still what `run-claude.sh` uses.

**Plugin**

- **FR-003** `claude-plugin/bin/backroom-project` (bash) prints, for a
  directory, `project: <name>` and `backroom_home: <path>` if the directory's
  main checkout is a registered project whose target is `claude` or `both`, and
  otherwise `not a Backroom project: <reason>` with exit 1. It reads the
  registry, targets file and Backroom home from `backroom.conf` in the plugin
  folder, which `install.sh` writes.
- **FR-004** `claude-plugin/commands/pm.md` is generated by `install.sh` when it
  builds the plugin: a short header, then the text of `claude-plugin/pm.md`
  unchanged. The header runs `backroom-project` on the session's working
  directory first; if it fails, the PM says the repo is not a Backroom project,
  names `install.sh --project <path> --name <name> --target claude`, and stops.
  Otherwise it takes Backroom's home from the printed `backroom_home:` line
  where `pm.md` says `BACKROOM_HOME`, and treats `$ARGUMENTS` as the owner's
  first message. One PM text, two ways in. The header's frontmatter has
  `allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/bin/backroom-project:*)`, so the
  check runs without a prompt in the owner's default permission mode (the
  probe found it silently does not run otherwise). This is the only command the
  plugin lets run without a prompt; the owner approved it
  (`docs/superpowers/need-review/2026-12-02-pm-command-project-check-permission.md`).
- **FR-005** `claude-plugin/hooks/hooks.json` registers
  `claude-plugin/hooks/push-guard` as a `PreToolUse` hook on `Bash`. The hook is
  bash with sed and grep only (no new dependency). It reads the command and
  `cwd` from its JSON input, runs `backroom-project` on `cwd`, and does nothing
  unless it is a Backroom project and the command holds `git push` or
  `backroom-claude --open-pr` (allowed, under the same unsure rules). Then it
  returns `permissionDecision: deny` with a reason for the cases in story 4
  scenarios 2 and 2b, and no decision (no output) for the allowed forms.
  When in doubt it denies: the guard only allows a push whose repo and target it
  can read for certain from the command text and the session's folder (owner
  decision, `docs/superpowers/need-review/2026-12-02-push-guard-deny-when-unsure.md`).
  The guard is an allowlist: it allows only the exact safe forms of story 4
  scenario 2c and denies every other command that holds a push
  (`docs/superpowers/need-review/2026-12-02-push-guard-allowlist.md`).
- **FR-006** The plugin bundles every superpowers skill that `claude-plugin/pm.md`
  or the two agent files name, copied from the superpowers fork at install
  time, in addition to the skills it bundles today. A test fails if a named
  skill is missing from the built plugin.
- **FR-007** The built plugin's `plugin.json` version is the version in the
  repo plus `+<short commit of the install ref>`, so `claude plugin update`
  sees each new install.

**install.sh**

- **FR-008** `install.sh` builds the plugin in
  `$HERMES_HOME/backroom/claude/marketplace/backroom/` with a
  `marketplace.json` for a marketplace named `backroom-local` next to it. The
  launcher's `--plugin-dir` points at that folder.
- **FR-009** `--claude-scope none|user|repo` goes with `--project`, `--name`
  and a `claude` or `both` target. It is saved per project in
  `$HERMES_HOME/backroom/claude-scopes`, one `<name> <scope>` line. A project
  with no line is `none`.
- **FR-010** For `user`: if `backroom-local` is not in
  `claude plugin marketplace list`, `claude plugin marketplace add <dir>
  --scope user`; else `claude plugin marketplace update backroom-local`. Then
  `claude plugin install backroom@backroom-local --scope user`, or
  `claude plugin update backroom@backroom-local --scope user` if it is
  installed. For `repo`: the same with `--scope local`, run from the project
  repo, then the git-ignore check of story 3 scenario 2.
- **FR-011** `install.sh` with no flags does FR-010 for each project's saved
  scope. A `user` install is done once per run, however many projects have it.
- **FR-012** A `claude plugin` command that fails stops the installer with the
  command's output and the step.

**PM, docs and checks**

- **FR-013** `claude-plugin/pm.md`: when the final review approves, the PM
  runs `backroom-claude --open-pr <slug>` itself, as the Hermes reviewer pushes
  and opens the PR, and sends the owner the PR link. The subagents still never
  push, and nobody pushes in any other way.
- **FR-014** `tests/check_install.sh` checks, for a project with scope `user` or
  `repo`, that `claude plugin list` shows `backroom@backroom-local` enabled in
  that scope. `docs/usage.md` and `docs/setup.md` describe `backroom-claude`
  with no path, `/backroom:pm`, `--claude-scope`, which pushes run, and how to
  remove the plugin (`claude plugin uninstall backroom@backroom-local
  --scope user|local`). The CHANGELOG gets an entry.
- **FR-015** The plan's first task checks on the owner's Claude Code, and
  records the result as a decision: `${CLAUDE_PLUGIN_ROOT}` and the
  command's inline shell run in a plugin command; `claude plugin` commands
  give the results FR-010 relies on. If one does not hold, the developer stops
  with a deviation.

## Failure handling

| Failure | Result |
|---|---|
| `backroom-claude` with no path outside a git repo | Stops, names `backroom-claude <repo>`, starts nothing. |
| `/backroom:pm` outside a Backroom project | Says so, names the install command, does nothing else. |
| The hook cannot read its input | It returns `deny` for any input holding `push`, and nothing otherwise. A push never runs unasked in a Backroom project. |
| A push is denied | Claude Code shows the hook's reason; the PM tells the owner and does not retry another way. |
| The guard cannot read where a push goes (`-C`, `--git-dir`, command substitution, `eval` and the like) | Denied, with a reason that names the plain form to use. |
| A `claude plugin` command fails during install | The installer stops at that step with the output; a rerun retries. |
| `.claude/settings.local.json` would be committed | The installer adds it to `.git/info/exclude`. |
| The hook command fails to start (for example a plugin path with a space) | Claude Code treats it as no decision and the push runs unguarded; the hook command quotes `${CLAUDE_PLUGIN_ROOT}` and a test runs it from a path with a space. |

## Success criteria

- **SC-001** From inside a registered repo or one of its worktrees,
  `backroom-claude` starts the session with no argument.
- **SC-002** After one install with a scope, `/backroom:pm` starts the PM in a
  plain `claude` session in that project, and says "not a Backroom project"
  elsewhere.
- **SC-003** In a Backroom session a feature-branch push in an allowed form
  runs, and no force push, deletion or push to `main` or `dev` written as a
  plain command, or with quotes, backslashes, variables, command substitution
  or `eval` in the forms the tests list, runs. The guard reads command text, so
  it protects against agent mistakes and ordinary commands, not a deliberate
  attempt to hide a push (for example building the word from variables).
  GitHub branch protection on `main` and `dev`, set by the owner, is what
  refuses such a push on the server (see Assumptions).
- **SC-004** Nothing is written to `~/.claude` except by `claude plugin`
  commands, and nothing to a project's commits.
- **SC-005** `bash tests/run.sh` prints `ALL PASSED`.

## Assumptions

- The push guard is a safety net for agent mistakes, not a sandbox. The
  owner turns on GitHub branch protection for `main` and `dev` on each
  project's repo (GitHub Pro, or a public repo, is needed for private repos);
  that is the hard stop for pushes to those branches. `docs/setup.md` says so.

- The slug stays `backroom-claude-auto-repo`, the branch made when the feature
  was only the launcher change.
- Pushes to `dev` are blocked as well as `main`: `dev` only moves by merged
  pull requests and fast-forwards, as in every Backroom flow.
- In a plain `claude` session the owner's own permission settings apply, so
  the PM asks before many commands. The launcher stays the hands-off way.
- The launcher still loads the superpowers plugin, so a launcher session may
  list a superpowers skill twice (as `superpowers:` and `backroom:`). That is
  harmless.
- `--claude-scope none` does not remove a plugin installed before; the docs
  give the uninstall command.
- Tests use a fake `claude`; no test runs the real one.

## Out of scope

- Writing the plugin or settings into `~/.claude` or a repo's committed
  `.claude/` by hand.
- Removing the plugin automatically when the scope changes.
- `/backroom:pm` for `hermes`-only projects.
- Changes to the Hermes side or to `run-claude.sh`.
