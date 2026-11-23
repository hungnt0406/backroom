# The vendored-skill checks and `SOURCE` wording differ slightly from the plan

- **Decision** — In `tests/test_repo.sh`, the marker checked in the vendored
  files is chosen per file: `XML rules` in `xml-essentials.md`, `mxCell` in
  `xml-reference.md`, `ermaid` in `mermaid-reference.md`, `require` in
  `mermaid-to-drawio.js`, `node find-shapes.js` in `find-shapes.js`. In
  `SOURCE`, the changed links are described without writing out the
  `raw.githubusercontent.com/jgraph/drawio-mcp` URL.
- **Context** — The plan checks `#` in every reference file and `require` in
  both scripts. The upstream `xml-essentials.md` has no `#`, and
  `find-shapes.js` uses `fetch`, not `require`. The plan's `SOURCE` text
  contains the exact URL that the "no download from jgraph/drawio-mcp" check
  (and FR-002) forbids anywhere in the folder.
- **Options considered** — (a) Edit the upstream files to fit the checks:
  rejected, the files must be copied as they are. (b) Drop the checks. (c) Pick
  a marker that is really in each file, and reword `SOURCE`.
- **Reasoning** — (c) keeps each check meaningful and keeps the vendored files
  identical to upstream, except for the three links FR-002 allows.
- **Impact** — None on behaviour. `SOURCE` still names the repo, the commit,
  the date and the one change (FR-003).
- **Next steps** — None.
