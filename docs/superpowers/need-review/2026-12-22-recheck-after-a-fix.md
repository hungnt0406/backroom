# A recheck after a fix uses one reviewer

- **Decision** — `/backroom:review <slug> --recheck` runs one reviewer, on the `review-break-it` model, over the fixes
  since the last review. A full review runs instead after more than 300 changed lines of code since the last full
  review, or a change to the spec, a public interface, the data model or a dependency. It also runs when the branch has
  taken in `dev` since, or holds a commit that is not a fix.
- **Context** — Each fix round reran all three reviewers on the whole diff, even for a fix of a few dozen lines.
- **Options considered** — Always three reviewers; resume the reviewer that reported the finding; one fresh reviewer.
- **Reasoning** — A resumed reviewer rereads its whole old context on every turn, and `review.md` already holds what a
  fresh one needs. The reviewer must also look for other paths to the same failure: in the build that led to this, a
  correct fix of the reported path left others open.
- **Impact** — Cheaper fix rounds. The limit is counted from the last full review, so rechecks cannot add up to a large
  unreviewed change. The Spec and Standards reviewers do not see the fix.
- **Next steps** — The owner adjusts the 300 lines, a guess, after some use.
- **Why this needs review** — Approved verbally, logged for re-review. A recheck can let a branch ship.
- **Trade-off** — Cost and time of a fix round, against the coverage of a full review.
- **Alternatives — pros & cons**
  - *Always three reviewers*: pro, widest coverage; con, three runs for a small fix.
  - *Resume the old reviewer*: pro, it knows the finding; con, a large context to reread, and it is anchored to its
    first view.
