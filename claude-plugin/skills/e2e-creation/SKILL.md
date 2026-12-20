---
name: e2e-creation
description: Use for /backroom:e2e. Sets up a repo's end-to-end tests (Launch, Doctor, Drive, Evidence, Cleanup and a feature map), adds one e2e test per acceptance scenario of a spec, or runs a drift pass that fixes the e2e files and reports a broken app.
---

# e2e creation

Optional. Nothing in the kit requires e2e. When `AGENTS.md` has an `e2e:` line
under `## Tests`, build and review run it; otherwise they skip it and say
`e2e: not set up (run /backroom:e2e)`.

## Sources

- pstack `create-verification-skill` and `maintain-verification-skill`: the
  backbone (repo interview, Launch / Doctor / Drive / Evidence / Cleanup,
  feature map, prove before handover, drift pass).
- Playwright Test Agents (`npx playwright init-agents --loop=claude`):
  planner, generator, healer for web apps; the healer may never weaken an
  assertion to make a test pass.
- Anthropic `webapp-testing`: server lifecycle helper (`with_server.py`) and
  reconnaissance-then-action (look at the page, then pick selectors).
- Matt Pocock `tdd`: test only at public seams, no tautological tests, no mock
  drift.
- Superpowers `verification-before-completion`: no "passes" claim without the
  command output.

## Mode 1: setup (`/backroom:e2e`, once per repo)

1. Interview the repo, not the owner: the surface (web UI, CLI, API,
   library), how it starts, how an agent can drive it, what evidence it can
   capture, whether two instances can run side by side. Ask only what the
   code cannot show.
2. Build and start the app. If it does not build or start, report that first
   and stop; never write tests against a broken base.
3. Pick the harness: Playwright for web (using Playwright's test agents when
   the project already uses Playwright Test), a PTY or script for a CLI,
   plain HTTP for an API. Prefer the repo's existing harness. A new
   dependency needs the owner's approval first.
4. Write `e2e/README.md` with:
   - **Launch**: the command and the ready signal.
   - **Doctor**: one read-only health check.
   - **Drive**: real selectors or commands from this repo.
   - **Evidence**: what to capture and where it is kept.
   - **Cleanup**: kill only what the run started; evidence survives.
5. Seed a feature map `e2e/features/`, one file per user-facing feature (top
   3 to 5 to start): what it is, how a user reaches it, how to drive it, the
   end state that proves it works.
6. Write one test, run the whole loop once (launch, doctor, drive, evidence,
   cleanup), and confirm the evidence still exists after cleanup.
7. Add `e2e: <command>` under `## Tests` in `AGENTS.md`. Commit.

## Mode 2: per feature (`/backroom:e2e <slug>`)

One e2e test per acceptance scenario in `docs/tasks/<slug>/spec.md`, mapped by
name in the feature map (`e2e/features/`). Each is seen failing once (see the
rules). Commit.

## Mode 3: drift pass (`/backroom:e2e maintain`)

Compare the feature map with the app. A wrong description or a broken harness:
fix the e2e files. The app itself is broken: report it, never change a test to
hide it. Commit only e2e files.

## Rules for every test

- Drive the real user path, never internal setters or test-only endpoints.
- Check side effects (files, rows, messages) as well as what is visible.
- Mocks only at boundaries the production code already isolates.
- Stable handles (roles, labels, data attributes, prompt strings), no fixed
  sleeps.
- Each new test must be seen failing once: break the behaviour on purpose,
  confirm the test catches it, restore.
- A failing test is fixed in the test only when the test is wrong. Never
  weaken an assertion or skip a test to get green.
- Report the command and its output; "passes" without output does not count.
