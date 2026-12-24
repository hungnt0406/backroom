# <Feature name>: design

**Date:** YYYY-MM-DD
**Status:** Draft, awaiting review

## Summary

<Two to four sentences: what is being built and why.>

<Always add the concept picture, Before and After from the owner's side:
![Concept](images/<this file's name without .md>-concept.drawio.svg)
then one sentence saying what to notice. The diagram guide is Backroom's
claude-plugin/skills/backroom-kit-design/diagrams.md.>

## User stories

<Rank by priority (P1 first). Each story must be testable on its own: if only
this one were built, it would still be useful.>

### 1. <Short title> (P1)

<The story in plain language.>

**Independent test:** <how to check this story by itself>

**Acceptance scenarios**

1. **Given** <starting state>, **when** <action>, **then** <result>.

## Architecture

<If the feature adds or changes components, or the connections between them,
show it as a draw.io diagram:
![Architecture](images/<this file's name without .md>-architecture.drawio.svg)
then say in a few lines what is new and what is unchanged. Otherwise write
"No change to the architecture." and add no image.

Add the other diagrams the guide's table asks for (user flow, states, screen
sketch, data model), each with one sentence saying what to notice, named
images/<this file's name without .md>-<topic>.drawio.svg.

If the project builds a web app, a mobile or desktop app, or an API that
clients call: add a sequence diagram for each user flow the feature adds or
changes, named images/<this file's name without .md>-sequence-<flow>.drawio.svg.
Show the user, each component, the messages in order (solid arrows for calls,
dashed for replies), and an alt frame for each failure path in Failure
handling. Start from templates/diagrams/sequence.drawio.

Every diagram: the guide's rules (one question, about nine boxes, plain words,
one accent colour for what is new), a .drawio source and its export, made with
drawio -x -f svg -e -b 10 -o <name>.drawio.svg <name>.drawio
Both files go in docs/superpowers/specs/images/ and are committed with the spec.>

## Requirements

<Numbered, one behaviour each. Mark anything undecided with
NEEDS CLARIFICATION and resolve every marker before asking for approval.>

- **FR-001** <The system must ...>

## Failure handling

| Failure | Result |
|---|---|
| <what goes wrong> | <what the system does> |

## Success criteria

<Measurable, and stated without naming a technology.>

- **SC-001** <measurable outcome>

## Assumptions

<Choices made without asking, because the answer would not change the design
or the tests.>

## Out of scope

<What this feature deliberately does not do.>
