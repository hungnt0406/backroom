# /backroom:build stops when build: is a provider/model

- **Decision** — If `backroom-kit-models <worktree> build` prints a value with
  `/`, `/backroom:build` tells the owner `build:` must be a Claude name
  (`opus`, `sonnet`, `haiku`, `inherit`) and stops.
- **Context** — The builder is the `backroom-kit-builder` Claude subagent
  (spec story 4). Only reviewers have an opencode path. The spec does not say
  what happens with a `provider/model` build model.
- **Options considered** — stop with a clear message; silently fall back to
  `inherit`; run the builder through opencode (new scope).
- **Reasoning** — A silent fallback would build on a model the owner did not
  pick. An opencode builder is not in the spec.
- **Impact** — Clear failure instead of a surprise model. No new behaviour.
- **Next steps** — If the owner wants opencode builders, that is a new
  feature.
