# Ship and merge flags: design

**Date:** 2026-12-25
**Status:** Approved by the owner, 2026-12-25 (asked for in the session, as a flag)

## Summary

`/backroom:flow [<slug>] --ship` goes on after a passing review: it runs
`/backroom:ship`'s checks, pushes the feature branch and opens the pull request to
`dev`. Without the flag the flow is unchanged and never pushes.
`--merge`, on `/backroom:ship` or beside `--ship` on the flow, also merges that pull
request into `dev`. It extends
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

### 2. Merge into dev in the same command (P1)

**Independent test:** in a scratch repo with a passing review, run
`/backroom:ship <slug> --merge`; the pull request is merged into `dev`.

**Acceptance scenarios**

1. **Given** `--merge` on `/backroom:ship`, **when** the pull request is open, it can
   merge and every check passed, **then** it is merged into `dev` and the merge
   commit is reported.
2. **Given** `--ship --merge` on the flow, **when** the review passes, **then** it
   ships and merges the same way.
3. **Given** `--merge`, **when** checks are still running, **then** it waits for them,
   at most 30 minutes; if one fails or time runs out, it does not merge and says so.
4. **Given** `--merge` without `--ship` on the flow, **when** it starts, **then** it
   says `--merge` needs `--ship` and changes nothing.
5. **Given** no `--merge`, **when** the pull request is open, **then** it stops there,
   as today.

## Architecture

No change to the architecture. The flow command gains one section that follows the
ship command's sections; the ship command's merge section also accepts the flag.

## Requirements

- **FR-001** The flags may stand before or after the slug, and are not part of it.
- **FR-002** Nothing merges without `--merge` or the owner's later message, and never
  into `main`. Only the commit that was pushed may be merged.
- **FR-003** The usage guide and changelog must describe both flags, and the README
  `--ship`.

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

- Merging into `main`, fixing a failed ship check, and watching CI.
