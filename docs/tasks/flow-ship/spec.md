# /backroom:flow --ship: design

**Date:** 2026-12-25
**Status:** Approved by the owner, 2026-12-25 (asked for in the session, as a flag)

## Summary

`/backroom:flow [<slug>] --ship` goes on after a passing review: it runs
`/backroom:ship`'s checks, pushes the feature branch and opens the pull request to
`dev`. Without the flag the flow is unchanged and never pushes. It extends
[kit-flow](../kit-flow/spec.md), and replaces its FR-008 and its "Shipping" out of
scope line when the flag is given.

## User stories

### 1. Ship after a clean review (P1)

**Independent test:** in a scratch repo with a passing review, run
`/backroom:flow <slug> --ship`; a pull request to `dev` is open and not merged.

**Acceptance scenarios**

1. **Given** `--ship`, **when** a round ends `VERDICT: PASS`, **then** the flow runs
   the ship checks, pushes the feature branch, opens or reuses its pull request to
   `dev`, and reports the link and CI status.
2. **Given** `--ship` and a passing review with no later commits, **when** the flow
   starts, **then** it goes straight to shipping.
3. **Given** `--ship`, **when** the flow stops without a PASS, **then** it pushes
   nothing.
4. **Given** `--ship`, **when** a ship check fails, **then** it stops before pushing,
   and says which check and why.
5. **Given** no flag, **when** a round ends `VERDICT: PASS`, **then** it pushes
   nothing and says the next step is `/backroom:ship <slug>`.

## Architecture

No change to the architecture. The flow command gains one section that follows the
ship command's existing sections 1 to 3.

## Requirements

- **FR-001** The flag may stand before or after the slug, and is not part of it.
- **FR-002** The flow must never merge, with or without the flag.
- **FR-003** The README, usage guide and changelog must describe the flag.

## Failure handling

| Failure | Result |
|---|---|
| A conflict with `dev`, failing tests or another ship check | Stops before pushing and reports it |
| The push or the pull request fails | Stops and reports it; `/backroom:flow <slug> --ship` tries again |

## Success criteria

- **SC-001** With the flag and no stop, one command ends at an open pull request.

## Assumptions

- As in kit-flow, the tests check the command's text, not a live session.

## Out of scope

- Merging, fixing a failed ship check, and watching CI.
