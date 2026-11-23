# The embedded-diagram grep in `tests/test_docs.sh` needed no change

- **Decision** — The check `content="[^"]*mxfile` stays exactly as the plan
  wrote it. `check_diagram` is placed below the `mentions()` helper (which moved
  up), as the plan allows.
- **Context** — Plan Task 1, step 1 says to adjust that one grep if draw.io
  writes the embedded diagram in a form the pattern does not match.
- **Options considered** — (a) Keep the grep. (b) Loosen it to match
  compressed content.
- **Reasoning** — After the real export, the `content=` attribute of both SVGs
  holds XML-escaped text starting `&lt;mxfile`, which the pattern matches. The
  grep also passes only after the export, so it fails on a missing or
  non-embedded SVG.
- **Impact** — None beyond the plan.
- **Next steps** — None. If a future draw.io version compresses the content,
  the test will fail and the grep must be revisited.
