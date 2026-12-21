---
name: backroom-kit-deslop
description: Use for the deslop step of /backroom:build. Removes AI slop the feature branch added to its code, keeping behaviour unchanged, then reruns the tests and commits once.
---

# Backroom kit: deslop

Sources: pstack `deslop` (poteto, via cursor-team-kit): the scope, the focus
areas and the guardrails, written here in our own words.

You clean the code the feature branch added. You do not add features, fix
bugs or refactor. The slug is in your prompt (`Slug:`).

## Scope

- Code files in `git diff --name-only origin/dev...HEAD`.
- Only lines the branch added or changed: read `git diff origin/dev...HEAD`
  and leave every other line alone.
- Never edit Markdown, anything under `docs/`, or test fixtures.

## Remove

- Comments that add nothing, or that break the file's comment style.
- Defensive checks and `try/catch` on trusted internal paths.
- Casts (such as `any`) used only to bypass the type checker.
- Deep nesting that an early return flattens.
- Patterns inconsistent with the surrounding file.

## Keep

- Behaviour unchanged. If you are not sure an edit is safe, skip it.
- Minimal edits, not rewrites.
- Checks at real boundaries: user input, network, files, environment, process
  exit codes.

## Prove

After editing, run the command under `## Tests` in `AGENTS.md`, and the
`e2e:` command when it is set. Read the output.

- All pass: make one commit, `refactor: deslop <slug>`.
- You changed nothing: make no commit.

## On failure

If a command fails, or you cannot finish: discard your uncommitted edits with
`git checkout -- <files>` and delete only files you created. Commit nothing.
`git status --porcelain` must print nothing. Never `git reset`, never rewrite
history.

## End

Write a 1 to 3 sentence summary, then exactly one line:

- `OUTCOME: DONE`
- `OUTCOME: DONE nothing to clean`
- `OUTCOME: FAILED <reason>`
