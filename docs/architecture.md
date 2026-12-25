# Architecture

This page explains how Backroom works inside: projects, the three roles, the life of a
task on the kanban board, how branches and worktrees are used, and the rules
that keep parallel work from corrupting the repo. The full design is in
[the design spec](superpowers/specs/2026-11-14-backroom-design.md).

## Projects

Backroom installs onto any git repo on GitHub. Each project is a full team: a Telegram bot, the profiles `pm-<name>`, `developer-<name>` and `reviewer-<name>` with their own models, and a kanban board `<name>` whose default workdir is the project's repo. The name is the board slug and the profile suffix. Backroom itself is the project `backroom`.

```text
$HERMES_HOME/backroom/projects      one line per project: <name> <repo path>
$HERMES_HOME/profiles/pm-<name>     .env: BACKROOM_PROJECT, _REPO, _HOME, bot token, owner, models
```

There is **one gateway** per machine, because Hermes supports only one. The `default` profile's gateway serves every project's PM, each on its own bot from its own `.env`, and runs the dispatcher for every board. Boards are isolated by Hermes: tasks of one project never appear on another project's board or run in another project's repo.

The role files, the spec template, `install.sh` and the runner live only in the Backroom repo; a project gets nothing copied into it. The PM reads the template from `$BACKROOM_HOME`. Specs, plans and decision records go in the project repo, on the feature branch. The PM learns its project from `BACKROOM_PROJECT`; the developer and reviewer learn it from the `project:` line, the eighth line of every task body.

## Roles

Three Hermes profiles per project do the work.

| Profile | Model | Role |
|---|---|---|
| `pm-<name>` | `claude-opus-5-5` | Talks to the owner on Telegram, writes specs and plans, creates board tasks. The only profile with a messaging platform. |
| `developer-<name>` | `cliproxy/claude-sonnet-5-5` (opencode) | A thin wrapper: starts opencode on the task and reports its outcome line to the board. Writes no code itself. |
| `reviewer-<name>` | `gpt-6.1-sol` | Reviews inside Hermes, never edits the work, merges nothing. After the last task it reviews the feature, pushes `feature/<slug>` and opens a pull request to `dev`. |

The models shown are the defaults; each project's are its own. Each role's instructions live in `profiles/<role>/SOUL.md`, the same for every project, and reach each project's profile through `install.sh`.

## Two harnesses

![Claude Code support architecture](superpowers/specs/images/2026-12-24-remove-claude-pm-design-architecture.drawio.svg)

Backroom has two places to run Claude Code, next to opencode. The designs are in [the Claude Code support spec](superpowers/specs/2026-11-29-claude-code-support-design.md) and [the Claude kit spec](superpowers/specs/2026-12-20-claude-kit-design.md).

- **A Hermes developer harness.** The developer picks its runner by the model name. `claude-code/<model>` runs `bin/run-claude.sh`, which starts `claude -p` in the task's worktree with `--model <model>`, bypass permission mode, the headless rules, the superpowers plugin and Backroom's skills, and without the owner's own Claude Code settings or session history. Anything else runs `bin/run-opencode.sh`. Both runners print the same `LOG:` and `OUTCOME:` lines and the developer handles them the same way. Set `CLAUDE_BIN` to use another program for `claude`.
- **The Claude kit.** The owner runs the `/backroom:*` commands in their own Claude Code session (see [usage](usage.md#the-claude-kit)). `/backroom:build` starts the `backroom-kit-builder` subagent, and `/backroom:review` starts three reviewers, each a `backroom-kit-reviewer` subagent or an opencode run. No Hermes, Telegram or board is involved.

`claude/settings.json` is the deny list for the Hermes developer's Claude Code runs. It denies what `opencode.json` denies (`sudo`, `git push`, `rm -rf /*`, `rm -rf ~*`, and reading or editing `~/.ssh` and `~/.hermes`), and a test fails if the two drift apart. Every run passes it with `--settings`, so it holds in bypass mode and inside subagents.

It does not apply to the kit, which runs with the owner's own Claude Code settings. The kit pushes only in `/backroom:ship` (which `/backroom:flow --ship` runs) and `/backroom:tend`: the feature branch, by name, with no force. Nothing in Backroom enforces that; [branch protection](setup.md#protect-main-and-dev-on-github) does. Each project's harness choice is its target, kept in `$HERMES_HOME/backroom/targets` (see [setup](setup.md#hermes-claude-code-or-both)).

## Task lifecycle

![Task lifecycle](images/task-lifecycle.drawio.svg)

- The developer ends its run with exactly one line: `OUTCOME: DONE`, `OUTCOME: DEVIATION <reason>` or `OUTCOME: FAILED <reason>`. A failed run is retried once, then the task is blocked as `failed twice`.
- The reviewer rejects with findings the developer must fix. On the third rejection of the same task it blocks it as `rejected three times`.
- A work item departs from the spec when it needs a change to scope, a public interface, the data model, a new dependency, or tasks added or dropped. Then the task is blocked with a reason that starts with `deviation:`.
- A blocked task wakes the PM, which messages the owner. A task that is only waiting in review does not.

## Branches and worktrees

- The repo's checkout stays on `dev` and only moves by fast-forward to GitHub's `dev`.
- Each feature request gets one branch, `feature/<slug>`, created by the PM from `origin/dev` in the worktree `<repo>/.worktrees/feature/<slug>`. The spec, the plan, the PM's records and every task's commits go on it. A replacement for a task blocked on a deviation uses the same branch.
- All tasks of a feature share that branch and worktree. In split mode each task after the first has the previous one as its parent, so they run one at a time. Different features can run in parallel.
- The developer records the branch head as `base: <commit>` in a task comment when a task starts; the reviewer reviews `git diff <base>..HEAD`.
- When the last plan task is done, the PM creates a final review task (`plan_task: final`). The reviewer checks the whole feature (`git diff origin/dev...HEAD`), and on approval pushes the feature branch and opens a pull request to `dev`. You merge it on GitHub.
- To promote, the PM opens a pull request from `dev` to `main` in the project's repo; you merge it and reply `merged`, and the PM fast-forwards local `main` and `dev` to GitHub's. Only the `backroom` project's PM then runs the installer, which updates every project's team, and restarts the gateway, and only when no task is running on any board.
- Agents never push `dev` or `main` and never merge into them. The developer and PM never push; the reviewer's only push is the feature branch, in a final review.

## Single and split mode

| Mode | When | Runtime cap | Review |
|---|---|---|---|
| single | the plan has 5 tasks or fewer and should fit one 2-hour run | 2h | one developer run builds everything, one review |
| split | everything else | 1h per task | each plan task is built and reviewed separately, with dependencies as parent links |

The PM proposes the mode in the model question and the owner can change it in the same 3 minutes. The mode is written at the top of the plan along with the two models.

## The merge lock

The PM fast-forwards the `dev` checkout to GitHub's `dev` when it promotes. To keep that from interleaving with other writes to the checkout, it first takes a lock, the directory `<repo>/.git/backroom-merge.lock`, created with `mkdir`, and releases it in the same command. It never holds the lock while it waits for the owner. Specs, plans and records go on the feature branch in its own worktree and need no lock. If `mkdir` fails, someone else holds the lock: wait and retry. A lock that never frees is covered in [troubleshooting](troubleshooting.md).

## Board settings

There is one dispatcher for every board on the machine, run by the `default` profile's gateway. `install.sh` therefore sets these on `default`:

- `kanban.max_in_progress_per_profile 1`: each profile runs one task at a time, so each project runs at most one developer task and one reviewer task.
- `kanban.max_in_progress`: 2 times the number of registered projects, the most tasks running at once.
- `kanban.failure_limit 2`: a task is blocked after 2 failed runs.
- `kanban.auto_decompose false`: tasks come only from the plan.

They apply to all boards. Projects have different profiles, so one project's running task never blocks another's.

## When the PM may message the owner

Only for a design question, spec approval, the mode and model question, a plan that does not fit the spec, a blocked task, one summary with the pull request link when a feature's final review is done, one line confirming that tasks were created, and a short answer to a question. In a turn the board starts, anything else gets the reply `[SILENT]`. Hermes rejects `[SILENT]` when the owner's own message started the turn, so there the PM always answers.

## Why install reads from `main`

Backroom's first project is Backroom: agents edit the files that control them. `install.sh` therefore reads every installed file from `main` with `git show`, not from the working tree. A change the agents make reaches the live profiles only after the owner merges the promotion pull request from `dev` to `main` and replies `merged` in the `backroom` chat; that PM then runs the installer for every project.

## Where records live

| Folder | Holds |
|---|---|
| `docs/superpowers/specs/` | approved specs, in the project repo |
| `docs/superpowers/plans/` | plans, with the mode and models at the top |
| `docs/superpowers/decisions/` | choices the agents made without asking |
| `docs/superpowers/need-review/` | anything the owner should look at |

These folders are in each project's own repo. The format of decision records is in [AGENTS.md](../AGENTS.md). Every file is listed in [the records index](superpowers/README.md).

---

[← Back to README](../README.md)
