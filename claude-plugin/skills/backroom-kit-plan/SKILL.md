---
name: backroom-kit-plan
description: Use for /backroom:plan. Turns an approved docs/tasks/<slug>/spec.md into docs/tasks/<slug>/plan.md - an Interfaces section first, then vertical-slice tasks with Waits on, Seams and Proof - and commits it.
---

# Backroom kit: plan

Sources: Superpowers writing-plans (bite-sized, testable tasks), Matt Pocock
tracer bullets (vertical slices, test at the seams), pstack architect and
smallest change (interfaces first, prefactor before the change).

Read `AGENTS.md`, `GLOSSARY.md` and `docs/tasks/<slug>/spec.md`, then the code
the spec touches. Do not write feature code.

## 1. Interfaces first

Before any task, write `## Interfaces`:

- How callers use the new code: the commands, functions or endpoints, with
  example calls and what they return or print.
- The types and data shapes that cross a module boundary.
- The module shape: which modules are new, which change, and what each one
  owns. Keep what the code already has; add the least.

## 2. Tasks

Then write `## Tasks`. Each task is a vertical slice: it cuts through every
layer needed so that, on its own, it shows one behaviour working end to end.
Not "write the model", then "write the API", then "write the UI".

Order: removals and prefactoring (making the change easy without changing
behaviour) first, then the slices, most important first.

Each task has:

- `### Task <n>: <title>`
- `Waits on:` the task numbers it needs first, or `none`.
- `Files:` the files it creates or changes. This is the only place for file
  paths; the rest of the task describes behaviour, so it does not go stale.
- `Seams:` the public seams its tests drive (a command, an exported function,
  an endpoint). Tests go through these, never through internals.
- `What:` the behaviour, and the spec scenarios (story and number) it covers.
- `Proof:` the command whose output shows the task works, and what that
  output must show.

Every acceptance scenario in the spec must be covered by some task. Add no
work the spec does not ask for.

## 3. Write and commit

Write `docs/tasks/<slug>/plan.md`: a title, a link to the spec, the test
command from `AGENTS.md`, `## Interfaces`, `## Tasks`. Commit it on the feature
branch with `docs: plan for <slug>`. Never push.

Do not ask for approval of the plan. Tell the owner it is ready, list the task
titles, and say the next step is `/backroom:build <slug>`.
