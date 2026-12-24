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
With it, show the concept picture (Before and After), so a misunderstanding
shows now and not after the spec is written. Follow
`${CLAUDE_PLUGIN_ROOT}/skills/backroom-kit-design/diagrams.md`, draw it in a
temporary folder outside the repo (`mktemp -d`), export a PNG and give the
owner its full path. Keep the source for step 6.
Ask "Is that right?" and wait for a yes. If the owner corrects you, fix the
picture and play back again. Do nothing else until the play-back is confirmed.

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

Write `docs/tasks/<slug>/spec.md` with the sections below, in this order.
Choose and draw its diagrams by
`${CLAUDE_PLUGIN_ROOT}/skills/backroom-kit-design/diagrams.md`. The concept
picture is always there: move its source from step 1 and update it to match
what was decided since. Each diagram is a `.drawio` source and its
`.drawio.svg` export in `docs/tasks/<slug>/images/`, named `<slug>-<kind>`.

```markdown
# <Feature name>: design

**Date:** YYYY-MM-DD
**Status:** Draft, awaiting review

## Summary
Two to four sentences: what is built and why.
![Concept](images/<slug>-concept.drawio.svg)
One sentence: what to notice.

## User stories
### 1. <Short title> (P1)
The story in plain language.
**Independent test:** how to check this story by itself.
**Acceptance scenarios**
1. **Given** <state>, **when** <action>, **then** <result>.

## Architecture
What is new and what is unchanged, with the architecture diagram, or "No
change to the architecture." Then the other diagrams the feature needs, each
with one sentence saying what to notice.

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
the spec, its images and the glossary on the feature branch with
`docs: spec for <slug>`. Never push.

## 8. Ask for approval

Tell the owner the spec path, the concept picture's path and a short summary, and ask them to approve it.
If they ask for changes, make them, commit, and ask again. When approved, set
`**Status:**` to `Approved by the owner, YYYY-MM-DD`, commit, and say the next
step is `/backroom:plan <slug>`.
