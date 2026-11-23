# draw.io diagrams: design

**Date:** 2026-11-22
**Status:** Draft, awaiting review

## Summary

The two Mermaid diagrams in the docs are hard to read. The README's "How it
works" flowchart runs in one long line to the right, and both use Mermaid's
default colours. Replace both with draw.io diagrams: a `.drawio` source file
plus an exported `.drawio.svg` image that the docs embed. Both are laid out
top to bottom, in greyscale only.

## User stories

### 1. Readable "How it works" diagram in the README (P1)

A reader opening the README on GitHub sees a narrow diagram that reads top to
bottom. It has two clear parts: building a feature, then releasing it.

**Independent test:** open `README.md` on GitHub, or the SVG in a browser.
The image is taller than it is wide and uses no colour other than black, white
and greys.

**Acceptance scenarios**

1. **Given** the README, **when** it is rendered on GitHub, **then** "How it
   works" shows the image `docs/images/how-it-works.drawio.svg` and no
   Mermaid block.
2. **Given** the image, **when** a reader follows the arrows from the top,
   **then** they see this order: Owner → PM (Telegram) → Kanban board →
   Developer (opencode) ⇄ Reviewer (reject loop) → PR to `dev` → owner merges
   → PM opens PR to `main` → owner merges → `main`.
3. **Given** the image, **then** the side paths are shown as dashed arrows:
   a blocked task goes from the board to the PM, and a decision needed goes
   from the PM to the Owner.

### 2. Readable task lifecycle diagram in architecture.md (P2)

`docs/architecture.md` "Task lifecycle" shows a draw.io image of the task
states in the same style.

**Independent test:** open `docs/architecture.md` on GitHub.

**Acceptance scenarios**

1. **Given** `docs/architecture.md`, **when** it is rendered, **then** "Task
   lifecycle" shows `docs/images/task-lifecycle.drawio.svg` and no Mermaid
   block.
2. **Given** the image, **then** it shows the states todo, ready, running,
   review, done and blocked, and the same transitions and labels as the
   current Mermaid diagram (dependencies done; dispatcher starts the
   developer; OUTCOME DONE; approved; rejected; deviation, failed twice, or
   timed out; deviation, rejected three times). The flow runs top to bottom,
   from todo to done.

### 3. Diagrams stay editable (P3)

Someone who wants to change a diagram can open it in draw.io, edit it and
export it again.

**Independent test:** open `docs/images/how-it-works.drawio` in the draw.io
app and export it with the command in `docs/images/README.md`.

**Acceptance scenarios**

1. **Given** `docs/images/README.md`, **then** it names each diagram and gives
   the exact export command (`drawio -x -f svg -e -b 10 -o <name>.drawio.svg
   <name>.drawio`), and says to commit the `.drawio` and the `.drawio.svg`
   together.

## Requirements

- **FR-001** Add `docs/images/how-it-works.drawio` and its export
  `docs/images/how-it-works.drawio.svg`.
- **FR-002** Add `docs/images/task-lifecycle.drawio` and its export
  `docs/images/task-lifecycle.drawio.svg`.
- **FR-003** Each SVG is exported with the diagram embedded (`-e`), so opening
  the SVG in draw.io gives back the editable diagram.
- **FR-004** Style: white background, white or light grey (`#f5f5f5`) box
  fills, dark grey or black (`#333333`/`#000000`) strokes, arrows and text.
  No other colours. Main flow uses solid arrows. Side paths (blocked, decision
  needed) use dashed arrows. Every arrow keeps its label from the current
  Mermaid diagram.
- **FR-005** Layout is top to bottom. The "How it works" diagram is no wider
  than about 700 px at scale 1, so GitHub never shrinks its text below a
  readable size. It groups its nodes in two labelled frames, "Build a feature"
  and "Release". Owner, PM and the board are in the first. PR to `dev`,
  the `dev` branch and `main` are in the second.
- **FR-006** `README.md` "How it works" replaces the Mermaid block with
  `![How it works](docs/images/how-it-works.drawio.svg)`. `docs/architecture.md`
  "Task lifecycle" replaces its Mermaid block with
  `![Task lifecycle](images/task-lifecycle.drawio.svg)`. The text and tables
  around them stay as they are.
- **FR-007** Add `docs/images/README.md` with what is in acceptance scenario
  3.1.
- **FR-008** `tests/test_docs.sh` no longer requires a Mermaid block. For
  README.md and docs/architecture.md it checks that the page has no
  `` ```mermaid `` block and links to its `.drawio.svg`. For each of the two
  diagrams it checks that the `.drawio` and the `.drawio.svg` exist, that the
  SVG begins with an `<svg` element, and that the SVG holds the embedded
  diagram (its `content=` attribute contains `mxfile`). The tests do not need
  draw.io installed.
- **FR-009** Add a CHANGELOG entry under Unreleased (or the top section)
  saying the docs diagrams are now draw.io images.

## Failure handling

| Failure | Result |
|---|---|
| `drawio` is not on PATH when the developer runs | The developer ends with `OUTCOME: FAILED drawio CLI not found` and does not hand-write an SVG. |
| The export fails or prints an error and writes no file | Same as above, with the error output. |
| The `.drawio` and `.drawio.svg` drift apart later | Not checked by tests. `docs/images/README.md` says to export again and commit both files together. |

## Success criteria

- **SC-001** Neither README.md nor docs/architecture.md contains a Mermaid
  block.
- **SC-002** On GitHub, the "How it works" image is taller than it is wide,
  and its labels can be read without zooming.
- **SC-003** Both images use only black, white and greys.
- **SC-004** `bash tests/run.sh` prints `ALL PASSED`.

## Assumptions

- The owner approved draw.io as a new tool. It is installed on the owner's Mac
  with Homebrew (`/opt/homebrew/bin/drawio`, version 32.7.4). It is only
  needed to edit and export diagrams, not to run Backroom or its tests.
- The developer calls the `drawio` CLI directly. The draw.io agent skill is
  not installed, because agents may not write under `~/.hermes` or
  `~/.config/opencode`. The developer may write the diagram as Mermaid and
  convert it (`drawio -x -f xml -o x.drawio x.mmd`), or write the draw.io XML
  by hand. Either way it then sets the greyscale style and layout in the
  `.drawio` file. The `.mmd` file is not committed.
- SVG, not PNG, because it is text, small, sharp at any size and easy to diff.
- Diagrams in old plans under `docs/superpowers/plans/` are records and stay
  as they are.
- Images live in `docs/images/` because that folder sits next to the other
  docs, and README links to it with a relative path.

## Out of scope

- Other diagrams, or new diagrams.
- Dark mode variants of the images.
- A CI or test check that the SVG matches its `.drawio` source.
- Changes to the text of the docs, apart from the image links.
