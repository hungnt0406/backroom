# The draw.io sources are written as mxGraph XML, not converted from Mermaid

- **Decision** — Both `.drawio` files were written by hand as mxGraph XML with
  explicit geometry, the greyscale style from FR-004, and fixed edge waypoints
  for the side loops. No `.mmd` draft was made. The SVGs were produced only by
  `drawio -x -f svg -e -b 10`; none was written or edited by hand.
- **Context** — Plan tasks 2 and 3, step 1 allow either a Mermaid draft
  converted with `drawio -x -f xml`, or direct XML.
- **Options considered** — (a) Mermaid draft, convert, then restyle every cell.
  (b) Write the XML directly.
- **Reasoning** — The converted file would need every cell's style, frame
  container and loop route rewritten anyway to meet the spec (two frames, side
  loops, dashed edges, top-to-bottom, at most 700 px wide). Direct XML gave that
  layout in one pass. I checked each result in a preview PNG (kept outside the
  repo): no overlapping labels, no arrow through a box, read top to bottom.
- **Impact** — The `.drawio` files are plain, reviewable XML. `how-it-works` is
  652 px wide and 1072 px tall at scale 1.
- **Next steps** — None. Anyone editing a diagram follows `docs/images/README.md`.
