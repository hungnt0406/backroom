# Diagrams

Each diagram is a draw.io source file and an SVG exported from it. The docs
show the SVG. The SVG also holds the diagram, so it opens in draw.io too.

| Diagram | Source | Shown in |
|---|---|---|
| How it works | `how-it-works.drawio` | `README.md` |
| Task lifecycle | `task-lifecycle.drawio` | `docs/architecture.md` |
| Two harnesses | `two-harnesses.drawio` | `docs/architecture.md` |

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
