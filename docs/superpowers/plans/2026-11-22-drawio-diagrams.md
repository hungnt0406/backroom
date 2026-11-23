Mode: single
Developer model: cliproxy/claude-sonnet-5-5
Reviewer model: gpt-6.1-sol

# draw.io Diagrams Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the two Mermaid diagrams (README "How it works", docs/architecture.md "Task lifecycle") with greyscale, top-to-bottom draw.io diagrams exported as SVG with the diagram embedded.

**Architecture:** Each diagram is a `.drawio` source in `docs/images/` plus its export `<name>.drawio.svg` made with the draw.io CLI (`drawio -x -f svg -e -b 10`). The docs embed the SVG with a Markdown image link. `tests/test_docs.sh` checks the files and links without needing draw.io.

**Tech Stack:** draw.io desktop CLI (`/opt/homebrew/bin/drawio`, 32.7.4, already installed; owner approved), Markdown, bash 3.2.

**Spec:** `docs/superpowers/specs/2026-11-22-drawio-diagrams-design.md`

## Global Constraints

- Test command: `bash tests/run.sh` from the repo root must print `ALL PASSED`.
- Shell: bash, `set -u` and `pipefail`, macOS bash 3.2.
- Colours: only white (`#ffffff`), light grey (`#f5f5f5`) fills, `#333333` or `#000000` strokes, arrows and text. No other `fillColor`, `strokeColor` or `fontColor` values anywhere in the `.drawio` files.
- Layout: top to bottom. `how-it-works` at most about 700 px wide at scale 1.
- Main flow arrows solid; side paths (blocked, decision needed) `dashed=1`.
- Export command, exactly: `drawio -x -f svg -e -b 10 -o docs/images/<name>.drawio.svg docs/images/<name>.drawio`.
- If `drawio` is not on PATH, or an export fails or writes no file: end with `OUTCOME: FAILED drawio CLI not found` (or the export error). Never hand-write or hand-edit an SVG.
- Do not write under `~/.hermes` or `~/.config/opencode`; do not install the draw.io agent skill. Do not commit `.mmd` or preview PNG files.
- Tests must not need draw.io installed.
- Do not change the docs' text apart from swapping the Mermaid blocks for image links. Old plans in `docs/superpowers/plans/` stay as they are.

## File Structure

```
docs/images/how-it-works.drawio          source, README diagram (Task 2)
docs/images/how-it-works.drawio.svg      export (Task 2)
docs/images/task-lifecycle.drawio        source, architecture diagram (Task 3)
docs/images/task-lifecycle.drawio.svg    export (Task 3)
docs/images/README.md                    how to edit and export (Task 1)
README.md                                "How it works" image link (Task 2)
docs/architecture.md                     "Task lifecycle" image link (Task 3)
tests/test_docs.sh                       diagram checks (Task 1)
CHANGELOG.md                             Unreleased entry (Task 3)
```

Tasks run in order (2 and 3 are independent of each other but both need Task 1's test).

---

### Task 1: Tests for draw.io diagrams, and the images README

**Files:**
- Modify: `tests/test_docs.sh` (the `for f in README.md docs/architecture.md` Mermaid loop)
- Create: `docs/images/README.md`

**Interfaces:**
- Produces: the test expects `docs/images/how-it-works.drawio(.svg)` linked from `README.md` as `docs/images/how-it-works.drawio.svg`, and `docs/images/task-lifecycle.drawio(.svg)` linked from `docs/architecture.md` as `images/task-lifecycle.drawio.svg`.

- [ ] **Step 1: Replace the Mermaid check in `tests/test_docs.sh`**

Replace the loop

```bash
for f in README.md docs/architecture.md; do
  if [ -f "$f" ] && grep -q '^```mermaid' "$f"; then echo "ok   $f has a mermaid diagram"; else echo "FAIL $f has a mermaid diagram"; fail=1; fi
done
```

with

```bash
# Diagrams are draw.io: a .drawio source and an SVG export with the diagram embedded.
# check_diagram <page> <name> <link as written in the page>
check_diagram() {
  local page=$1 name=$2 link=$3 src="docs/images/$2.drawio" svg="docs/images/$2.drawio.svg"
  if grep -q '^```mermaid' "$page"; then echo "FAIL $page has no mermaid block"; fail=1; else echo "ok   $page has no mermaid block"; fi
  if grep -qF -- "]($link)" "$page"; then echo "ok   $page shows $link"; else echo "FAIL $page shows $link"; fail=1; fi
  if [ -s "$src" ] && grep -q '<mxfile' "$src"; then echo "ok   $src is a draw.io file"; else echo "FAIL $src is a draw.io file"; fail=1; fi
  if [ -s "$svg" ] && grep -q '<svg' "$svg"; then echo "ok   $svg is an svg"; else echo "FAIL $svg is an svg"; fail=1; fi
  if [ -s "$svg" ] && grep -qE 'content="[^"]*mxfile' "$svg"; then echo "ok   $svg embeds its diagram"; else echo "FAIL $svg embeds its diagram"; fail=1; fi
}
check_diagram README.md how-it-works docs/images/how-it-works.drawio.svg
check_diagram docs/architecture.md task-lifecycle images/task-lifecycle.drawio.svg
mentions docs/images/README.md 'drawio -x -f svg -e -b 10'
```

The `mentions` helper is defined further down the file; move this block below the `mentions()` definition, or move `mentions()` above it. Also add `docs/images/README.md` to `DOCS` so its links are checked.

Note: `draw.io` may write the embedded diagram compressed or as escaped XML (`&lt;mxfile`). If, after Task 2's export, `content="...mxfile` does not match, look at the real SVG's `content=` attribute and adjust only this one grep to match what draw.io writes; say so in the task comment.

- [ ] **Step 2: Run it, expect FAIL** for the missing images and for the Mermaid blocks.

Run: `bash tests/test_docs.sh`

- [ ] **Step 3: Write `docs/images/README.md`**

```markdown
# Diagrams

Each diagram is a draw.io source file and an SVG exported from it. The docs
show the SVG. The SVG also holds the diagram, so it opens in draw.io too.

| Diagram | Source | Shown in |
|---|---|---|
| How it works | `how-it-works.drawio` | `README.md` |
| Task lifecycle | `task-lifecycle.drawio` | `docs/architecture.md` |

## Editing a diagram

1. Open the `.drawio` file in draw.io (`brew install --cask drawio`).
2. Keep the style: white or light grey boxes, black or dark grey lines and
   text, no colours. Solid arrows for the main flow, dashed for side paths.
   Top to bottom.
3. Export from the repo root:

   ```
   drawio -x -f svg -e -b 10 -o docs/images/<name>.drawio.svg docs/images/<name>.drawio
   ```

4. Commit the `.drawio` and the `.drawio.svg` together.
```

- [ ] **Step 4: Commit**

```bash
git add tests/test_docs.sh docs/images/README.md
git commit -m "test: docs diagrams are draw.io SVGs"
```

### Task 2: "How it works" diagram

**Files:**
- Create: `docs/images/how-it-works.drawio`, `docs/images/how-it-works.drawio.svg`
- Modify: `README.md` (the ```` ```mermaid ```` block under `## How it works`)

- [ ] **Step 1: Write the diagram.** Either write a Mermaid draft in `$TMPDIR` and convert it (`drawio -x -f xml -o docs/images/how-it-works.drawio $TMPDIR/how-it-works.mmd`), or write mxGraph XML directly. Then edit the `.drawio` so that:

  - Frame "Build a feature" (container, `#ffffff` fill, `#333333` stroke, label top-left) holds, top to bottom: `Owner` (ellipse) → `PM (Telegram)` → `Kanban board` (cylinder) → `Developer (opencode)` → `Reviewer`.
  - Frame "Release" below it holds: `PR to dev` → `dev branch` → `main branch`.
  - Solid labelled arrows, labels exactly: Owner→PM `request`; PM→Kanban board `spec + plan`; Kanban board→Developer (no label); Developer→Reviewer `review requested`; Reviewer→Developer `reject` (routed on the side, as a loop); Reviewer→PR to dev `final review: push, PR`; PR to dev→dev branch `owner merges`; dev branch→main branch `PM opens PR, owner merges`.
  - Dashed arrows (`dashed=1`) on the side: Kanban board→PM `blocked`; PM→Owner `decision needed`.
  - Boxes `fillColor=#f5f5f5;strokeColor=#333333;fontColor=#000000`; edges `strokeColor=#333333;fontColor=#000000;edgeStyle=orthogonalEdgeStyle`. No other colours. Total width ≤ about 700 px.

- [ ] **Step 2: Export.** `drawio -x -f svg -e -b 10 -o docs/images/how-it-works.drawio.svg docs/images/how-it-works.drawio`. Check the result by exporting a preview PNG to `$TMPDIR` (`drawio -x -f png --width 1400 -o $TMPDIR/hiw.png docs/images/how-it-works.drawio`) and looking at it: no overlapping labels, no arrows through boxes, reads top to bottom, taller than wide. Fix the `.drawio` and re-export until it does.

- [ ] **Step 3: Swap the README block.** Replace the whole ```` ```mermaid … ``` ```` block under `## How it works` with one line:

```markdown
![How it works](docs/images/how-it-works.drawio.svg)
```

- [ ] **Step 4: Run** `bash tests/test_docs.sh`. The README and how-it-works checks pass (architecture ones may still fail until Task 3).

- [ ] **Step 5: Commit**

```bash
git add docs/images/how-it-works.drawio docs/images/how-it-works.drawio.svg README.md
git commit -m "docs: How it works diagram in draw.io"
```

### Task 3: "Task lifecycle" diagram and CHANGELOG

**Files:**
- Create: `docs/images/task-lifecycle.drawio`, `docs/images/task-lifecycle.drawio.svg`
- Modify: `docs/architecture.md` (the ```` ```mermaid ```` block under `## Task lifecycle`), `CHANGELOG.md`

- [ ] **Step 1: Write the diagram**, same style rules as Task 2. States as rounded boxes, plus a filled black start dot and an end dot (circle with ring, black/white only). Top to bottom: start → `todo` → `ready` → `running` → `review` → `done` → end, with `blocked` to the side. Transitions and labels exactly:
  - start → todo
  - todo → ready `dependencies done`
  - ready → running `dispatcher starts the developer`
  - running → review `OUTCOME DONE`
  - review → done `approved`
  - review → running `rejected` (side loop)
  - running → blocked `deviation, failed twice, or timed out`
  - review → blocked `deviation, rejected three times`
  - done → end

- [ ] **Step 2: Export and check**, as Task 2 Step 2, with `task-lifecycle`.

- [ ] **Step 3: Swap the block in `docs/architecture.md`** for:

```markdown
![Task lifecycle](images/task-lifecycle.drawio.svg)
```

- [ ] **Step 4: CHANGELOG.** Under `## [Unreleased]` add:

```markdown
### Changed

- The docs diagrams ("How it works" in the README, "Task lifecycle" in `docs/architecture.md`) are now greyscale, top-to-bottom draw.io diagrams in `docs/images/`, exported as SVG with the diagram embedded. See `docs/images/README.md` to edit them.
```

- [ ] **Step 5: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 6: Commit**

```bash
git add docs/images/task-lifecycle.drawio docs/images/task-lifecycle.drawio.svg docs/architecture.md CHANGELOG.md
git commit -m "docs: Task lifecycle diagram in draw.io"
```
