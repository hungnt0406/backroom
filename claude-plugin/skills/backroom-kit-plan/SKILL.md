---
name: backroom-kit-plan
description: Use for /backroom:plan. Turns an approved docs/tasks/<slug>/spec.md into docs/tasks/<slug>/plan.md - an Interfaces section first, then vertical-slice tasks with Waits on, Seams and Proof - commits it, and has one reviewer try to break it.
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

## 4. Break the plan

A builder follows the plan exactly, so a flaw in it comes back as a blocking
finding after everything is built. One fresh reviewer looks for those now. It
is one round: never review the plan a second time.

1. Model: `"${CLAUDE_PLUGIN_ROOT}/bin/backroom-kit-models" <worktree> review-plan`.
2. Write the prompt below to a new file from `mktemp`, outside the repo.
3. Start the reviewer. A model with a `/`: run
   `"${CLAUDE_PLUGIN_ROOT}/bin/backroom-kit-review" <worktree> <model> <prompt-file>`
   in the background; it stops itself after 10 minutes with no output or 30
   minutes in all. Otherwise: a `backroom-kit-reviewer`
   subagent on that model (`inherit` passes no model) with the file's contents
   as its prompt.

```
BACKROOM KIT REVIEW
Worktree: <absolute worktree path>
Axis: Plan
Spec: docs/tasks/<slug>/spec.md
Plan: docs/tasks/<slug>/plan.md

No code is written yet. Assume the builder follows the plan exactly: where
does the result break? "The plan says so" is not evidence that it is right.

1. For every command, process start, job and endpoint in the plan, list the
   steps in the plan's order. Mark each step that writes data or has an
   outside effect.
2. For each marked step: if any LATER step fails, is refused or never runs,
   what state is left behind, and who sees it?
3. Ask the same for running twice, running at the same time, being killed
   halfway, and a dependency that is down or slow.
4. Check that two parts that must agree (a check and what it checks, a writer
   and its reader) use the same rules.
5. Read the source of the code the plan calls. Do not guess what it does.

A finding counts only with the plan's lines, a concrete scenario (state,
action, result), who is harmed, and what the plan should say instead. Drop
what you cannot trace. Wording, style and missing detail are not findings.

Blocking: the built feature would behave wrongly, lose or corrupt data, open
a security hole, or cut off live users. Minor: everything else, including a
mistake the builder hits at once when a command or test fails.

Say of each finding whether it is a plain correction or needs an owner decision
(it changes scope, behaviour, a public interface or the data model). At most
12 findings, blocking first. Never edit files.

End with exactly one line: VERDICT: PASS, or VERDICT: BLOCKING followed by
the number of blocking findings.
```

Read the verdict first. On `VERDICT: FAILED <reason>`, or when the reviewer
stopped with no verdict line: do not retry, ignore any findings it printed, and change nothing but the note below: the plan stands,
unreviewed. Otherwise handle the findings, blocking and minor:

- Check each one against the plan and the code. Drop a wrong one and keep the
  reason.
- A plain correction: fix the plan.
- One that needs an owner decision: ask the owner, all of them in one message,
  each with your recommendation. Wait, then change the plan, and the spec too
  when the decision changes it.

Add `## Plan review` at the end of the plan: the model, the reviewer's verdict
line, and one line per finding with what was done (fixed, decided by the owner,
or dropped and why). Commit with `docs: plan review for <slug>`.

## 5. Hand off

Do not ask for approval of the plan. Tell the owner it is ready, list the task
titles, say what the plan review changed (or that it failed, and why), and say
the next step is `/backroom:build <slug>`, or `/backroom:flow <slug>` to build,
review and fix until nothing blocks.
