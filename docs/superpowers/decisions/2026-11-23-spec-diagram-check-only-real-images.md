# The spec diagram check only reads lines that start with `![`

- **Decision** — In `tests/test_docs.sh`, the loop over spec diagrams only
  takes image links at the start of a line (`^!\[...\](images/....drawio.svg)`).
- **Context** — The plan's pattern matches any `](images/*.drawio.svg)`. Two
  specs mention such a link as an example inside backticks: the 2026-11-22
  drawio-diagrams spec (`images/task-lifecycle.drawio.svg`, a path that is not
  under `docs/superpowers/specs/`) and FR-011 of this spec (a placeholder with
  `<spec file name without .md>`). The plan expects the new check to pass for
  this spec's two diagrams, and it failed on both mentions.
- **Options considered** — (a) Keep the plan's pattern and drop the examples
  from the specs. (b) Skip the older spec by name. (c) Count only embedded
  images, which a spec writes on a line of their own.
- **Reasoning** — (c) needs no change to approved specs and no list of
  exceptions, and still catches a spec that embeds a missing or non-draw.io
  image.
- **Impact** — A spec that embeds a diagram inline in a sentence is not
  checked. The template puts the image on its own line.
- **Next steps** — None.
