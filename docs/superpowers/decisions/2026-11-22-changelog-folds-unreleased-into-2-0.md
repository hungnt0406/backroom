# CHANGELOG: the unreleased entries become part of 2.0

- **Decision** — The `2.0` entry in `CHANGELOG.md` is dated 2026-11-22 and
  also holds the items that were under `[Unreleased]` (feature branches and
  PRs, the fresh-machine installer, promotion, the docs and `test_docs.sh`).
  `[Unreleased]` stays as an empty heading. The README badge is 2.0. Docs add
  an "Upgrading from 1.x" section in `docs/setup.md`.
- **Context** — The plan says the changelog "has a `2.0` entry" and the badge
  goes to 2.0, but does not say what happens to the existing unreleased
  items. Those items have not been in any tagged version.
- **Options considered** — (a) Leave them under `[Unreleased]` beside a
  `2.0` entry that covers only multi-project. (b) Fold them into `2.0`, as
  chosen.
- **Reasoning** — The next release is 2.0, so everything unreleased ships in
  it. Leaving them under `[Unreleased]` would list changes as unreleased that
  2.0 contains.
- **Impact** — The date is the day of this work; the owner may change it when
  the release is cut. No version file besides the README badge is bumped.
- **Next steps** — The owner checks the date when merging to `main`.
