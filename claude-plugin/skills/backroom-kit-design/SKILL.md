---
name: backroom-kit-design
description: Use for /backroom:design. Turns an owner's request into an approved spec at docs/tasks/<slug>/spec.md on a new feature branch, by play-back, fact lookup, grilling in numbered rounds and quick prototypes.
---

# Backroom kit: design

Sources: Superpowers brainstorming (gated design before code), Matt Pocock
grilling (questions in rounds, each with a recommendation), pstack
in-your-own-words and prototype (play-back, settle choices by experiment).

Do not write code for the feature in this skill. The output is a spec.

## 1. Play back

Say in your own words, in a few lines: the goal (what the owner wants to be
true when this is done) and the problem (what is wrong or missing today).
Ask "Is that right?" and wait for a yes. If the owner corrects you, play back
again. Do nothing else until the play-back is confirmed.

## 2. Branch and worktree

Pick a short kebab-case slug for the feature. Run `git fetch origin`. If
`feature/<slug>` already exists, locally or on `origin`, stop and ask the
owner what to do. Otherwise:

```bash
git worktree add -b feature/<slug> .worktrees/feature/<slug> origin/dev
```

Work in that worktree from now on. Make sure `.worktrees/` is in
`.gitignore`.

## 3. Look up facts in the code

Every fact the code can answer (where things live, how they are called, what
tests exist, what the test command is, which libraries are present), look up
yourself. Never ask the owner a fact. Read `AGENTS.md` and `GLOSSARY.md`
first, and use the glossary's terms.

## 4. Grill in numbered rounds

Ask the open decisions (what only the owner can choose: behaviour, scope,
trade-offs) in rounds:

- Number every question. Ask at most five per round, most important first.
- Give each question your recommendation and the reason, worded so a plain
  "yes" accepts it.
- The owner may answer by number, or "yes" for all. Take the answers, then
  ask the next round only about what is still open or newly opened.
- Stop when no decision is left that would change the design or the tests.

## 5. Prototype instead of asking

When a quick experiment can settle a choice (does the library do X, how fast
is Y, what does the tool print), do the experiment instead of asking. Use a
throwaway folder outside the repo (`mktemp -d`), never the worktree, and
report the result in one or two lines. Delete the folder afterwards.

## 6. Write the spec

Write `docs/tasks/<slug>/spec.md` with these sections, in this order:

```markdown
# <Feature name>: design

**Date:** YYYY-MM-DD
**Status:** Draft, awaiting review

## Summary
Two to four sentences: what is built and why.

## User stories
### 1. <Short title> (P1)
The story in plain language.
**Independent test:** how to check this story by itself.
**Acceptance scenarios**
1. **Given** <state>, **when** <action>, **then** <result>.

## Architecture
What is new and what is unchanged, or "No change to the architecture."

## Requirements
- **FR-001** The system must ...

## Failure handling
| Failure | Result |
|---|---|

## Success criteria
- **SC-001** measurable outcome, no technology named

## Assumptions
## Out of scope
```

Rank user stories by priority (P1 first); each must be useful on its own.
Every acceptance scenario is a Given/When/Then a test can check. No
`NEEDS CLARIFICATION` may be left: resolve it with the owner, or by a
prototype, before asking for approval.

## 7. Glossary and commit

Add every new domain term to `GLOSSARY.md` (term, one-line meaning). Commit
the spec and glossary on the feature branch with
`docs: spec for <slug>`. Never push.

## 8. Ask for approval

Tell the owner the spec path and a short summary, and ask them to approve it.
Say that they can run `/backroom:flow <slug>` instead: it approves the spec,
then plans, builds, reviews and fixes.
If they ask for changes, make them, commit, and ask again. When approved, set
`**Status:**` to `Approved by the owner, YYYY-MM-DD`, commit, and say the next
step is `/backroom:plan <slug>`.
