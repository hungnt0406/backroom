# Architecture

This page explains how Backroom works inside: the three roles, the life of a
task on the kanban board, how branches and worktrees are used, and the rules
that keep parallel work from corrupting the repo. The full design is in
[the design spec](superpowers/specs/2026-11-14-backroom-design.md).

## Roles

Three Hermes profiles do the work. The `default` profile's gateway serves the PM and runs the board's dispatcher.

| Profile | Model | Role |
|---|---|---|
| `pm` | `claude-opus-5-5` | Talks to the owner on Telegram, writes specs and plans, creates board tasks. The only profile with a messaging platform. |
| `developer` | `cliproxy/claude-sonnet-5-5` (opencode) | A thin wrapper: starts opencode on the task and reports its outcome line to the board. Writes no code itself. |
| `reviewer` | `gpt-6.1-sol` | Reviews inside Hermes, never edits the work, merges approved branches into `dev`. |

Each profile's instructions live in `profiles/<name>/SOUL.md` and reach Hermes through `install.sh`.

## Task lifecycle

```mermaid
stateDiagram-v2
    [*] --> todo
    todo --> ready: dependencies done
    ready --> running: dispatcher starts the developer
    running --> review: OUTCOME DONE
    review --> done: approved and merged into dev
    review --> running: rejected
    running --> blocked: deviation, failed twice, or timed out
    review --> blocked: deviation, rejected three times
    done --> [*]
```

- The developer ends its run with exactly one line: `OUTCOME: DONE`, `OUTCOME: DEVIATION <reason>` or `OUTCOME: FAILED <reason>`. A failed run is retried once, then the task is blocked as `failed twice`.
- The reviewer rejects with findings the developer must fix. On the third rejection of the same task it blocks it as `rejected three times`.
- A work item departs from the spec when it needs a change to scope, a public interface, the data model, a new dependency, or tasks added or dropped. Then the task is blocked with a reason that starts with `deviation:`.
- A blocked task wakes the PM, which messages the owner. A task that is only waiting in review does not.

## Branches and worktrees

- The repo's checkout stays on `dev`. Task branches start from `dev`; the reviewer merges into `dev` there.
- Single mode: the branch is `task/<slug>`. Split mode: `task/<slug>-<n>` for plan task `n`. A replacement for a task blocked on a deviation gets `-r2` (or `-r3`) added.
- The board creates a worktree for each task under `<repo>/.worktrees/<branch>`.
- Agents never commit to `main` and never push, except that the PM promotes `dev` to `main` and pushes when the owner's own message asks it to. The developer and reviewer never push.

## Single and split mode

| Mode | When | Runtime cap | Review |
|---|---|---|---|
| single | the plan has 5 tasks or fewer and should fit one 2-hour run | 2h | one developer run builds everything, one review |
| split | everything else | 1h per task | each plan task is built and reviewed separately, with dependencies as parent links |

The PM proposes the mode in the model question and the owner can change it in the same 3 minutes. The mode is written at the top of the plan along with the two models.

## The merge lock

Two reviews can overlap, and the PM also writes into the `dev` checkout. To keep these writes from interleaving, everyone who writes to the checkout first takes a lock, the directory `<repo>/.git/backroom-merge.lock`, created with `mkdir`. The reviewer holds it through merge, tests and any rollback. The PM holds it while it copies a file in and commits it, and never while it waits for the owner. If `mkdir` fails, someone else holds the lock: wait and retry. A lock that never frees is covered in [troubleshooting](troubleshooting.md).

## Board settings

The board has one dispatcher for every board on the machine, run by the `default` profile's gateway. `install.sh` therefore sets these on `default`:

- `kanban.max_in_progress 2`: at most 2 tasks run at once.
- `kanban.failure_limit 2`: a task is blocked after 2 failed runs.
- `kanban.auto_decompose false`: tasks come only from the plan.

They apply to all boards, not only `backroom`.

## When the PM may message the owner

Only for a design question, spec approval, the mode and model question, a plan that does not fit the spec, a blocked task, one final summary, one line confirming that tasks were created, and a short answer to a question. In a turn the board starts, anything else gets the reply `[SILENT]`. Hermes rejects `[SILENT]` when the owner's own message started the turn, so there the PM always answers.

## Why install reads from `main`

Backroom's first project is Backroom: agents edit the files that control them. `install.sh` therefore reads every installed file from `main` with `git show`, not from the working tree. A change the agents make on `dev` reaches the live profiles only after the owner approves its promotion, which the PM carries out and follows with the installer.

## Where records live

| Folder | Holds |
|---|---|
| `docs/superpowers/specs/` | approved specs |
| `docs/superpowers/plans/` | plans, with the mode and models at the top |
| `docs/superpowers/decisions/` | choices the agents made without asking |
| `docs/superpowers/need-review/` | anything the owner should look at |

The format of decision records is in [AGENTS.md](../AGENTS.md). Every file is listed in [the records index](superpowers/README.md).

---

[← Back to README](../README.md)
