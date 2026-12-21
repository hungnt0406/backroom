# How the kit review counts its final VERDICT

- **Decision** — `review.md` ends in `VERDICT: BLOCKING <n>` where `<n>` is
  the blocking findings, plus one per reviewer that returned
  `VERDICT: FAILED`, plus one for failing tests or e2e, plus one per
  acceptance scenario with no evidence. Otherwise `VERDICT: PASS`.
- **Context** — The spec allows only `VERDICT: PASS` or `VERDICT: BLOCKING <n>`
  in the report, but also says a failed reviewer makes the verdict not PASS.
  It does not say what `<n>` is then.
- **Options considered** — a third report verdict `VERDICT: FAILED` (not in
  the spec); count each failure as one blocking item.
- **Reasoning** — Keeps the report's two verdict forms from the spec, and
  every problem that stops a ship shows up in the count.
- **Impact** — Build's one fix round also receives these items; a failed
  reviewer is not something the builder can fix, so the owner sees it in the
  report and re-runs review.
- **Next steps** — None.
