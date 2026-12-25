---
description: Set this repo up for the Backroom kit (AGENTS.md, GLOSSARY.md, docs/tasks/)
argument-hint: "[test command]"
---
# /backroom:init

Set the current repo up for the Backroom kit. The owner's words: $ARGUMENTS

## 1. Find the test command

Find it in the repo yourself; ask the owner only if you cannot. Look, in this
order, at: a test command the owner gave above, an existing `AGENTS.md`
`## Tests` section, `package.json` scripts (`test`), a `Makefile` `test`
target, `tests/run.sh`, `pyproject.toml`/`pytest.ini`, `Cargo.toml`, `go.mod`,
and the README. If you still find nothing, ask the owner once. If the owner
gives none, the command is `none yet`, and tell the owner that build and
review will only run e2e and proof commands until one is added.

## 2. Write or complete AGENTS.md

If `AGENTS.md` exists, add only the sections below that are missing, at the
end. Never rewrite, reorder or delete existing text, even inside a section
that is already there. If it does not exist, create it with all of them.

```markdown
## Tests

Run `<test command>` from the repo root. It must pass.

## Branches

- Each feature gets one branch, `feature/<slug>`, created from `origin/dev`,
  in the worktree `.worktrees/feature/<slug>`.
- Only `/backroom:ship` and `/backroom:tend` push, and only the feature
  branch. Nothing is ever force-pushed, and nothing is committed to `main` or
  `dev` directly. `/backroom:flow --ship` runs `/backroom:ship`.
- The owner merges pull requests into `dev`, or passes `--merge` to
  `/backroom:ship`, `/backroom:tend` or `/backroom:flow --ship`.

## Conventions

- No new dependencies without the owner's approval.
- Secrets never go in the repo.

## Records

Kit records live in `docs/tasks/<slug>/`: `spec.md`, `plan.md`, `review.md`,
and `need-review/` for anything the owner must decide. Terms go in
`GLOSSARY.md`.

## Models

- build: opus
- review-plan: cliproxy/gpt-6.2-sol
- review-spec: cliproxy/gpt-6.2-sol
- review-standards: opus
- review-break-it: cliproxy/gpt-6.2-sol
```

`## Models` holds exactly those five lines. A plain Claude name (`opus`,
`sonnet`, `haiku`, `inherit`) runs as a Claude subagent; any `provider/model`
runs through opencode.

If `.worktrees/` is not in `.gitignore`, add it.

## 3. Glossary and records folder

- Create `GLOSSARY.md` if missing, with only a `# Glossary` heading.
- Create `docs/tasks/` with an empty `.gitkeep` if missing.

## 4. Commit

Commit only the files you created or changed, on the current branch, with
`chore: set up the Backroom kit`. Never push. Then show the owner the test
command you chose and the `## Models` section, and say the next step is
`/backroom:design <request>`.
