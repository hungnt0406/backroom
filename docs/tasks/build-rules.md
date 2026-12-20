# /backroom:build rules

Status: agreed with the owner in design, 2026-12-20. Part of the claude kit
feature (`feature/claude-kit`); the spec will reference this file.

`/backroom:build` starts one fresh subagent that implements every task of the
plan, in plan order, in one session. The rules below bind that agent.

## Fixed rules

- Read `AGENTS.md`, the spec and the plan before changing anything.
- Stay inside the feature worktree.
- Commit on the feature branch. Never push.

## Stop on deviation

If the work cannot be done without changing scope, a public interface, the
data model, adding a dependency, or adding or dropping plan tasks: stop, write
a record in `docs/tasks/<slug>/need-review/`, where `<slug>` is the
feature's slug (format in `AGENTS.md`), commit it, and ask the owner instead of guessing.

## Commit checks

Save the starting commit before each task. A task counts as done only when
`git status --porcelain` prints nothing and at least one new commit was added
since that start commit.

## One retry

A failed task gets one more try, told why the first try failed. Its
uncommitted changes may still be there: run `git status` first, then finish
or revert them. A second failure stops the build and tells the owner which
task failed and why.

## Reviewer findings

When a review sends the work back, fix exactly the reviewer's findings,
copied word for word into the prompt, and nothing else.

## Handoff to review

When every plan task is done, the build runs `/backroom:review` itself. If the
review has blocking findings, the build fixes exactly those findings (see
"Reviewer findings") once, then stops and reports to the owner. It never
loops a second time.
