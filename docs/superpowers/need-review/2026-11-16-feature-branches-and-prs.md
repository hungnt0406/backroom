# Feature branches and pull requests replace local merges and PM pushes

- **Decision** — Each feature request gets one `feature/<slug>` branch. The
  reviewer merges nothing; its final review may push that feature branch (and
  only that) and open a pull request to `dev`. The PM no longer pushes: it
  opens a pull request from `dev` to `main` with `gh`. The owner merges both
  pull requests on GitHub. No agent pushes or merges `dev` or `main`.
- **Context** — Until now every task had its own branch, the reviewer merged
  into local `dev`, and the PM pushed `main` and `dev` after the owner's
  `promote`. No pull request ever existed, so the owner had nothing to review
  on GitHub.
- **Options considered** — Keep the local merge and push flow; one pull
  request per task; one pull request per feature (chosen); let an agent merge
  the pull requests; rely on GitHub branch protection.
- **Reasoning** — One pull request per feature gives the owner one place to
  review and merge. Letting the reviewer push only feature branches removes
  the PM's push of `dev` and `main`, the widest push the agents had. The owner
  keeps the merge into `dev` and `main`.
- **Impact** — The reviewer now has a push, which was denied before. Nothing
  enforces that it pushes only `feature/*`: it is an instruction, as the PM's
  rules were. A feature's tasks run one at a time, because a branch can be
  checked out in only one worktree. Setup now needs `gh` logged in with push
  access. This feature is built under the old rules; the new ones take effect
  after the install that follows its last direct promotion.
- **Next steps** — The owner merges this feature, promotes it, and watches the
  first feature run under the new flow, including the final review's push and
  pull request. The owner may delete merged feature branches on GitHub.
- **Why this needs review** — Status:
  approved verbally, logged for re-review. It changes which agent may push, and
  the repo is private on a free plan, so GitHub branch protection cannot
  enforce the rules; they live only in the instructions.
- **Trade-off** — Fewer pushes by agents and an owner-reviewed pull request,
  against giving the reviewer a push it did not have and relying on
  instructions alone.
- **Alternatives — pros & cons**
  - *Keep local merges and PM pushes* — Pros: no change, no `gh` needed.
    Cons: no pull request, the PM pushes `main` and `dev`.
  - *One pull request per task* — Pros: smaller reviews. Cons: many pull
    requests per feature, and later tasks depend on earlier ones being merged.
  - *One pull request per feature (chosen)* — Pros: one review for the whole
    feature; tasks share a branch. Cons: tasks run one at a time; a large pull
    request.
  - *An agent merges the pull requests* — Pros: no owner step. Cons: nobody
    looks before `dev` or `main` moves.
  - *GitHub branch protection* — Pros: enforced by GitHub. Cons: not available
    for a private repo on a free plan.
