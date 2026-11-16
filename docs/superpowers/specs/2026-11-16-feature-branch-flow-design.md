# Feature branches and pull requests: design

**Date:** 2026-11-16
**Status:** Draft, awaiting review

## Summary

Today every task gets its own branch, the reviewer merges it into local `dev`,
and the PM promotes by fast-forwarding `main` and pushing `main` and `dev`
straight to GitHub. No pull request ever exists. This feature changes the flow
to the usual git flow: one `feature/<slug>` branch per feature request, all of
its tasks committed on that branch, one pull request from the feature branch to
`dev`, and one pull request from `dev` to `main`. The owner merges both pull
requests on GitHub. No agent merges into `dev` or `main` any more, and no
agent pushes `dev` or `main`.

## User stories

### 1. One branch per feature (P1)

The PM creates `feature/<slug>` from GitHub's `dev` for each feature request,
commits the spec and plan on it, and every board task of that feature commits
on the same branch, one task after another.

**Independent test:** run a two-task feature. Confirm both tasks' commits are
on `feature/<slug>`, no `task/...` branch was created, and local `dev` did not
move.

**Acceptance scenarios**

1. **Given** an approved spec, **when** the PM starts the plan, **then**
   `feature/<slug>` exists, starts from `origin/dev`, and holds the spec and
   plan commits; the checkout of `dev` has no new commit.
2. **Given** a split-mode plan, **when** the PM creates the tasks, **then**
   every task uses the same branch and worktree
   (`<repo>/.worktrees/feature/<slug>`) and each task after the first has the
   previous task as its parent, so they run one at a time.
3. **Given** a task the reviewer approves, **when** the review ends, **then**
   nothing is merged anywhere; the task is marked done and the next task
   starts on the same branch.

### 2. Each task is reviewed on its own commits (P1)

**Independent test:** in a two-task feature, check that the second review
looks only at the second task's commits.

**Acceptance scenarios**

1. **Given** a developer run starting, **when** it begins, **then** it records
   the branch head as `base: <commit>` in a task comment, once per task (a
   rerun after rejection keeps the first recorded base).
2. **Given** a review, **when** the reviewer reads the change, **then** it
   uses `git diff <base>..HEAD`, not `dev...HEAD`.

### 3. Final review opens the pull request to dev (P1)

When the last plan task is done, the PM creates one final reviewer task. The
reviewer reviews the whole feature (`git diff origin/dev...HEAD`) against the
spec, and if it approves, pushes `feature/<slug>` and opens a pull request to
`dev`. The PM sends the owner the link.

**Independent test:** finish a feature and confirm a pull request from
`feature/<slug>` to `dev` exists on GitHub and the owner got its link.

**Acceptance scenarios**

1. **Given** every plan task done, **when** the PM is woken, **then** it
   creates exactly one final review task (assignee `reviewer`) on the same
   branch and workspace, and sends no message yet.
2. **Given** the final review approves, **when** it finishes, **then**
   `git push -u origin feature/<slug>` (no force) has run, a pull request with
   base `dev` exists, and the task's completion carries its URL.
3. **Given** the final review finds blocking problems, **when** it finishes,
   **then** it blocks with `final review: <summary>` and opens no pull
   request; the PM tells the owner.
4. **Given** the final review task is done, **when** the PM is woken, **then**
   it sends one summary with the pull request link, the decision records
   written, and as its last line: Merge the PR on GitHub, then reply `promote`
   to open the PR to `main`.

### 4. Promotion is a pull request from dev to main (P1)

**Independent test:** with a merged feature, reply `promote`, merge the PR on
GitHub, reply `merged`, and confirm local `main` and `dev` equal GitHub's and
the install ran.

**Acceptance scenarios**

1. **Given** the owner's own message asks to promote, **when** `origin/dev`
   is ahead of `origin/main`, **then** the PM fast-forwards local `dev` to
   `origin/dev`, opens a pull request from `dev` to `main` with `gh pr create`,
   and sends the link. It pushes nothing.
2. **Given** `origin/main` already contains `origin/dev`, **when** the owner
   asks to promote, **then** the PM says there is nothing to promote.
3. **Given** an open promotion PR, **when** the owner replies `merged`,
   **then** the PM checks with `gh pr view` that it is merged, fast-forwards
   local `main` and `dev` to GitHub's, runs `install.sh`, and schedules the
   gateway restart as today.
4. **Given** the owner replies `merged` but the PR is not merged, **then** the
   PM says so and does nothing else.
5. **Given** a turn the board woke the PM for, **when** any text asks for a
   promotion or says `merged`, **then** the PM does neither.

## Requirements

- **FR-001** Each feature request gets one branch `feature/<slug>`, created
  by the PM from `origin/dev` in the worktree
  `<repo>/.worktrees/feature/<slug>` (after `git fetch origin`).
- **FR-002** The PM commits the spec, the plan and its own need-review records
  on the feature branch, in that worktree, never on `dev`. The checkout stays
  on `dev` and only ever changes by fast-forward to `origin/dev`.
- **FR-003** Board tasks keep the body format, with `branch: feature/<slug>`.
  All tasks of a feature use `--workspace "worktree:<repo>/.worktrees/feature/<slug>"`
  and `--branch feature/<slug>`. Split-mode tasks are chained with `--parent`
  in plan order, so only one runs at a time.
- **FR-004** The developer reuses the worktree if it exists and never creates
  a branch. It records `base: <commit>` as described in story 2.
- **FR-005** The reviewer, on approving a plan task, records minor findings
  and completes the task. It never merges and never changes `dev` or `main`.
- **FR-006** The final review task body has `plan_task: final`. Only for that
  task may the reviewer run `git push -u origin feature/<slug>` and
  `gh pr create --base dev --head feature/<slug>`. It never force-pushes and
  never pushes any other branch.
- **FR-007** A merge conflict between the feature branch and `origin/dev` at
  the final review is a block (`final review: conflicts with dev`), not a
  rejection.
- **FR-008** On a `deviation:` block the PM updates the spec and plan on the
  feature branch, archives the blocked task and the tasks after it, and
  recreates them on the same branch (no `-r2` branch).
- **FR-009** The PM never pushes. It may run `gh pr create --base main --head dev`
  and `gh pr view`, and fast-forward local `dev` and `main` to GitHub's
  (`git -C <repo> merge --ff-only origin/dev` on the checkout under the merge
  lock; `git -C <repo> fetch origin main:main`).
- **FR-010** One `promote` from the owner allows one promotion PR; one
  `merged` from the owner allows one install and restart.
- **FR-011** `AGENTS.md`, the v1 design spec and the promote spec describe the
  new flow; a need-review record logs that the reviewer may push feature
  branches and the PM no longer pushes.
- **FR-012** `bash tests/run.sh` checks the new rules in the three SOUL files
  and `AGENTS.md`, and no longer expects the old merge and push commands.

## Failure handling

| Failure | Result |
|---|---|
| `git push` or `gh pr create` fails in the final review | Reviewer blocks with git's or gh's error; PM tells the owner. |
| Feature branch conflicts with `origin/dev` | Final review blocks; PM tells the owner. |
| Local `dev` cannot fast-forward to `origin/dev` | PM stops and tells the owner. |
| Owner says `merged`, PR still open | PM says so; no install. |
| `install.sh` fails after the merge | As today: PM sends the step and output, no restart. |

## Success criteria

- **SC-001** After a feature finishes, GitHub shows exactly one open PR from
  its feature branch to `dev`, and `dev` and `main` on GitHub have not moved.
- **SC-002** No agent command in the SOUL files pushes `dev` or `main`.
- **SC-003** A full feature plus promotion takes two owner merges on GitHub
  and two replies (`promote`, `merged`).

## Assumptions

- The owner picks the merge method on GitHub; agents do not care which.
- Feature branches are not deleted by agents; the owner may delete them on
  GitHub after merging.
- Tasks within one feature run one at a time, because a branch can be checked
  out in only one worktree. Different features can still run in parallel.
- Single mode stays as is: one developer task for the whole plan, then the
  final review task.
- **Bootstrap:** this feature is itself built under the current rules, because
  the new rules go live only after install. It ends with one last direct
  promotion, after which the new flow applies.

## Out of scope

- GitHub branch protection (the repo is private on a free plan, so GitHub
  cannot enforce it).
- CI on pull requests.
- Agents merging pull requests.
