# /backroom:flow --ship [--merge]: design

**Date:** 2026-12-25
**Status:** Approved by the owner, 2026-12-25 (asked for in the session, as a flag)

## Summary

`/backroom:flow [<slug>] --ship` goes on after a passing review: it runs
`/backroom:ship`, which checks and pushes the branch, opens the pull request to `dev`
and tends it with `/backroom:tend`. `--merge` beside it is passed on to ship, so the
pull request is merged into `dev` once it is ready. Without `--ship` the flow is
unchanged and never pushes. It extends [kit-flow](../kit-flow/spec.md), and replaces
its FR-008 and its "Shipping" out of scope line when the flag is given.

## User stories

### 1. Ship after a clean review (P1)

**Independent test:** in a scratch repo with a passing review, run
`/backroom:flow <slug> --ship`; a pull request to `dev` is open, tended and not merged.

**Acceptance scenarios**

1. **Given** `--ship`, **when** a round ends `VERDICT: PASS`, **then** the flow runs
   ship: the checks, the push, the pull request to `dev`, and tend, and gives tend's
   report.
2. **Given** `--ship` and a passing review with no later commits, **when** the flow
   starts, **then** it goes straight to shipping.
3. **Given** `--ship`, **when** the flow stops without a PASS, **then** it pushes
   nothing.
4. **Given** `--ship`, **when** a ship check fails, **then** it stops before pushing,
   and says which check and why.
5. **Given** no flag, **when** a round ends `VERDICT: PASS`, **then** it pushes
   nothing and says the next step is `/backroom:ship <slug>`.

### 2. Merge into dev in the same command (P1)

**Independent test:** in a scratch repo with a passing review, run
`/backroom:flow <slug> --ship --merge`; the pull request is merged into `dev`.

**Acceptance scenarios**

1. **Given** `--ship --merge` on the flow, **when** the review passes, **then** it runs
   ship with `--merge`, and tend merges the pull request once it is ready.
2. **Given** `--merge` without `--ship` on the flow, **when** it starts, **then** it
   says `--merge` needs `--ship` and changes nothing.
3. **Given** `--ship` without `--merge`, **when** the pull request is ready, **then** it
   is not merged.

## Architecture

No change to the architecture. The flow command gains one section that follows the
ship command's sections 1 to 3. Ship and tend are used as they are.

## Requirements

- **FR-001** The flags may stand before or after the slug, and are not part of it.
- **FR-002** The flow merges nothing without `--merge`, and never into `main`.
- **FR-003** The usage guide and changelog must describe both flags, and the README
  `--ship`. The branch rules `/backroom:init` writes must allow the flow to ship.

## Failure handling

| Failure | Result |
|---|---|
| A conflict with `dev`, failing tests or another ship check | Stops before pushing and reports it |
| The push or the pull request fails, or tend stops at a limit | Stops and reports it; `/backroom:flow <slug> --ship` tries again |

## Success criteria

- **SC-001** With the flag and no stop, one command ends at a pull request that is ready
  to merge, or merged with `--merge`.

## Assumptions

- As in kit-flow, the tests check the command's text, not a live session.

## Out of scope

- Merging into `main`, fixing a failed ship check before the push, and any change to
  ship or tend.
