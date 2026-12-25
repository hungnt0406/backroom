# <Feature name>: design

**Date:** YYYY-MM-DD
**Status:** Draft, awaiting review

## Summary

<Two to four sentences: what is being built and why.>

<Always add the concept picture, Before and After from the owner's side:
![Concept](images/<this file's name without .md>-concept.drawio.svg)
then, after a blank line, one sentence saying what to notice.
Load the spec-diagrams skill: it says which diagrams a spec needs, how they
look and how to export them.>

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
then, after a blank line, one sentence saying what to notice, and a few lines
on what is new and what is unchanged. Otherwise write
"No change to the architecture." and add no image.

Then add the other diagrams the spec-diagrams skill asks for, each with one
sentence saying what to notice, named
images/<this file's name without .md>-<kind>.drawio.svg. When three or more
parts talk to each other, that is a sequence diagram for each such flow
(-sequence-<flow>.drawio.svg): start from templates/diagrams/sequence.drawio.

Each .drawio source and its .drawio.svg export go in
docs/superpowers/specs/images/ and are committed with the spec.>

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
