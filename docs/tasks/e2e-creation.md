# e2e-creation skill (used by /backroom:e2e)

Status: agreed with the owner in design, 2026-12-20. Part of the claude kit
feature (`feature/claude-kit`); the spec will reference this file.

Optional. Nothing in the kit requires e2e. When `AGENTS.md` has an `e2e:` line
under `## Tests`, build and review run it; otherwise they skip it and say so.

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

## Modes

1. `/backroom:e2e` (setup, once per repo)
   - Interview the repo, not the owner: surface (web UI, CLI, API, library),
     how it starts, how an agent can drive it, what evidence it can capture,
     whether two instances can run side by side. Ask only what the code
     cannot show.
   - If the app does not build or start, report that first; never write
     tests against a broken base.
   - Pick the harness: Playwright for web (using Playwright's test agents
     when the project already uses Playwright Test), a PTY or script for a
     CLI, plain HTTP for an API. Prefer the repo's existing harness.
   - Write `e2e/README.md` with Launch (command and ready signal), Doctor
     (one read-only health check), Drive (real selectors or commands from
     this repo), Evidence (what to capture and where it is kept) and Cleanup
     (kill only what the run started; evidence survives).
   - Seed a feature map `e2e/features/`, one file per user-facing feature
     (top 3 to 5 to start): what it is, how a user reaches it, how to drive
     it, the end state that proves it works.
   - Write one test, run the whole loop once (launch, doctor, drive, evidence,
     cleanup), and confirm the evidence still exists after cleanup.
   - Add `e2e: <command>` under `## Tests` in `AGENTS.md`.
2. `/backroom:e2e <spec>` (per feature)
   - One e2e test per acceptance scenario in the spec, mapped by name in the
     feature map.
3. `/backroom:e2e maintain` (drift pass)
   - Compare the feature map with the app. Wrong description or broken
     harness: fix the e2e files. The app itself is broken: report it, never
     change a test to hide it.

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
