# Changelog

All notable changes to Backroom are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- `/backroom:tend <slug> [--merge]`: keeps a feature's PR to `dev` moving until it is ready: merges `origin/dev` in on a conflict, fixes review threads from writers and failing CI through the builder and review, pushes the feature branch (never force) and replies with the commit. It stops at ready, at 3 fix rounds or 2 hours, or to ask; it merges only with `--merge`. `/backroom:ship` now runs it after opening the PR. The new script `backroom-kit-pr-wait` waits on a PR and prints one JSON verdict. Based on pstack's babysit playbook (poteto).
- `/backroom:flow [<slug>] [--ship [--merge]]` takes a designed feature to a clean review without you: it approves the spec, writes the plan, builds, then reviews and fixes until nothing blocks, for at most 5 reviews. It takes ordinary decisions itself and records them in `docs/tasks/<slug>/need-review/`; it stops and asks when a decision goes against your answers or spec, adds a dependency, risks data or weakens security. With `--ship`, a passing review goes on to `/backroom:ship`, which opens the pull request and tends it; `--merge` is passed on to ship. Without `--ship` it never pushes. `/backroom:build` by itself is unchanged.
- Every spec opens with a concept picture (before and after), and has a user flow, architecture, sequence, state, screen or data diagram when the feature needs one. `/backroom:design` now draws diagrams, and shows the concept picture with the play-back, before its questions. The Telegram PM follows the same guide, the new shared skill `spec-diagrams`: one question per diagram, about nine boxes, plain words, and one accent colour for what is new.
- `/backroom:plan` has one reviewer try to break the plan before anything is built. Plain corrections go into the plan, and the owner is asked only about findings that need a decision. The model is the new `review-plan:` line under `## Models` (`inherit` when missing).
- `/backroom:review <slug> --recheck`: after a fix, one reviewer checks the fixes, other paths to the same failure and new problems, instead of three reviewers on the whole diff. Large or design-changing fixes still get the full review.
- `/backroom:build` has a deslop step after the builder and before the review: a fresh builder runs the new `backroom-kit-deslop` skill over the branch's code diff, removes AI slop without changing behaviour, reruns the tests and commits `refactor: deslop <slug>`. A failed pass is dropped (`git revert --no-edit` if it committed) and the build goes on to review. The skill is based on pstack's `deslop` (poteto).
- `install.sh --global` installs the Backroom Claude Code plugin (`/backroom:pm` and the kit) at user scope with no project, so it works in every repo. It writes `backroom/claude-global`; `install.sh` with no flags refreshes it even with no project registered, and `tests/check_install.sh` checks it in lines starting `global:`. A `claude` or `both` project gets a repo (local scope) install only when there is no global install.
- The Claude kit: `/backroom:init`, `/backroom:design`, `/backroom:plan`, `/backroom:build`, `/backroom:review`, `/backroom:e2e` and `/backroom:ship` commands in the Claude Code plugin, with the skills `backroom-kit-design`, `backroom-kit-plan`, `backroom-kit-review` and `e2e-creation`, the `backroom-kit-builder` and `backroom-kit-reviewer` subagents, and the scripts `backroom-kit-models` (reads `## Models` from `AGENTS.md`) and `backroom-kit-review` (runs one reviewer through opencode). `install.sh` puts them into the plugin beside `/backroom:pm`. Records go in `docs/tasks/<slug>/`.
- Claude Code as a developer harness: a developer model that starts with `claude-code/` (for example `claude-code/opus`) runs `bin/run-claude.sh` instead of `run-opencode.sh`. `claude/settings.json` is the deny list for every Claude Code run, and a test checks it denies what `opencode.json` denies.
- Backroom in a Claude Code session: `backroom-claude <repo>` starts a session where Claude Code is the PM and the `backroom-developer` and `backroom-reviewer` subagents do the work, with no Hermes or Telegram. `backroom-claude --open-pr <slug>` pushes the feature branch and opens its pull request to `dev`.
- `backroom-claude` with no path starts the session in the repo you are in (a subfolder or a feature worktree works; it starts in the main checkout).
- `/backroom:pm` in plain Claude Code: `install.sh --claude-scope none|user|repo` installs the Backroom plugin (a local marketplace, `backroom@backroom-local`) with `claude plugin` commands, so the PM starts from a plain `claude` session in a registered project. The scope is saved in `backroom/claude-scopes`, and `tests/check_install.sh` checks it.
- Feature-branch pushes in a Claude Code session run without a prompt when the command is exactly `git push [-u] origin <branch>` or `backroom-claude --open-pr <slug>`. A plugin hook denies every other push, including force pushes, deletions, mirror and `--all` pushes, pushes to `main` or `dev`, and pushes it cannot place. After the final review approves, the PM runs `backroom-claude --open-pr <slug>` itself and sends you the PR link. Headless runs still cannot push.
- `install.sh --target hermes|claude|both` installs a project for Hermes, Claude Code or both. Each project's target is kept in `backroom/targets`; `install.sh` with no flags updates each project for its own target, and `tests/check_install.sh` checks each for its target.
- Shared and per-role skills: `profiles/shared/skills/` goes to every role of every project, `profiles/<role>/skills/` to one role, and the shared and developer skills also go to opencode. The first shared skill is jgraph's draw.io skill, pinned at `a7d1ead` with its reference guides.
- Specs have an `## Architecture` section with draw.io diagrams, and a sequence diagram for each flow where three or more parts talk to each other. Example: `templates/diagrams/sequence.drawio`.

### Removed

- The PM in Claude Code: `/backroom:pm`, the `backroom-claude` launcher (with `--open-pr`), the `backroom-developer` and `backroom-reviewer` subagents, and the push guard hook. The `/backroom:*` kit is now the only Backroom flow in Claude Code. The next `install.sh` run deletes the old files; finish or drop a feature started with that PM first. Nothing in Backroom blocks a push from Claude Code any more, so turn on branch protection for `main` and `dev`. The Telegram team does not change.
- `install.sh --claude-scope none|user|repo`: it now stops with `--claude-scope was removed`. Use `--global` for every repo, or a `claude` project for one repo. The next install reads the old `backroom/claude-scopes` once and deletes it: a `user` line becomes the global install, `repo` and `none` lines become repo installs.

### Fixed

- A silent opencode run no longer waits for ever, for example after a usage limit. `backroom-kit-review` stops it after 10 minutes with no output or 30 minutes in all, and says why in its verdict; `/backroom:review` then runs that reviewer once more on `opus`. `run-opencode.sh` stops it after 30 minutes with no output.
- `backroom-kit-review` works with opencode 2.x, which has no `run --dir`: it changes to the worktree instead.
- `backroom-kit-review` and `run-opencode.sh` close opencode's stdin. When stdin was a pipe that stayed open, as in a Claude Code background command, opencode waited on it and the run hung with an empty log.

### Changed

- `/backroom:init` writes `cliproxy/gpt-6.2-sol` for `review-spec` and `review-break-it`. A repo that already has a `## Models` section keeps its own.
- The docs diagrams ("How it works" in the README, "Task lifecycle" in `docs/architecture.md`) are now greyscale, top-to-bottom draw.io diagrams in `docs/images/`, exported as SVG with the diagram embedded. See `docs/images/README.md` to edit them.

## [2.0] - 2026-11-22

### Added

- Multi-project: `install.sh --project <path> --name <name>` installs Backroom onto any git repo with a github.com `origin`. Each project gets its own Telegram bot, profiles `pm-<name>`, `developer-<name>` and `reviewer-<name>` with their own models, a kanban board `<name>` and a line in the registry (`$HERMES_HOME/backroom/projects`). One gateway serves every bot. `install.sh` with no flags updates every project.
- `install.sh --migrate` moves the 1.x team to the project `backroom`: it copies the three profiles, reassigns open tasks, moves notification subscriptions, takes the bot off the old `pm` and restarts the gateway. Owner-only; nothing is deleted.
- Board limits scale with projects: `max_in_progress_per_profile` 1 and `max_in_progress` 2 times the number of projects.
- A task body has an eighth line, `project: <name>`.
- The PM asks for the test command when a project has no `AGENTS.md`, and adds one as the plan's first task.
- `tests/check_install.sh` checks every registered project.
- `install.sh` now works on a fresh macOS or Linux machine: it installs Hermes and opencode if missing, checks the models, clones the superpowers fork at the commit in `superpowers.pin`, wires opencode without editing `opencode.json`, and sets up the gateway when none exists. The developer and reviewer models are settings (`BACKROOM_DEVELOPER_MODEL`, `BACKROOM_REVIEWER_MODEL`). `INSTALL.md` tells an AI agent how to drive the install.
- The PM promotes `dev` to `main`, pushes, reinstalls and restarts the gateway when the owner replies `promote`. `install.sh` keeps the existing bot token when none is given.
- README and docs: setup, usage, architecture, troubleshooting, and an index of specs, plans and records.
- `tests/test_docs.sh`, which checks that the docs exist and their relative links resolve.

### Changed

- The role files name no fixed profile or board; they use `BACKROOM_PROJECT` or the task's `project:` line. The spec template is read from `BACKROOM_HOME`.
- Only the `backroom` project's PM reinstalls Backroom after `merged`, and only when no task is running on any board. Other projects' `promote` and `merged` open and fast-forward in their own repo only.
- The PM's `.env` and shell gain `BACKROOM_PROJECT` and `BACKROOM_HOME`.
- The restart log of the `backroom` PM is `~/.hermes/profiles/pm-backroom/cache/scratch/backroom-restart.log`.
- Work for each feature goes on one `feature/<slug>` branch; the reviewer opens a PR to `dev` and the PM opens a PR from `dev` to `main`. No agent pushes or merges `dev` or `main`.

### Upgrading

- From 1.x, run `./install.sh --migrate` once, from a terminal, after this reaches `main`. See `docs/setup.md`. Until then the old `pm` cannot reinstall.

## [1.1] - 2026-11-15

### Changed

- `bin/version.sh` prints `backroom 1.1`.

## [1.0] - 2026-11-15

### Added

- The three-role team: PM, developer and reviewer Hermes profiles.
- `install.sh`, which installs or updates the profiles, and `tests/check_install.sh`.
- The board flow: tasks go from the PM through the developer and reviewer, and approved work is merged into `dev`.
- `bin/version.sh`, which prints `backroom 1.0`.
- The `bin/greet.sh` and `bin/shout.sh` trial scripts.

---

[← Back to README](README.md)
