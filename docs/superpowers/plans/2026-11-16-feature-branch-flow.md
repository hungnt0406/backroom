Mode: single
Developer model: cliproxy/claude-sonnet-5-5
Reviewer model: gpt-6.1-sol

# Feature Branches and Pull Requests Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace "task branch per task, reviewer merges into local `dev`, PM pushes `main` and `dev`" with "one `feature/<slug>` branch per feature, a final review that pushes it and opens a PR to `dev`, and a PR from `dev` to `main` that the owner merges".

**Architecture:** The change is to instructions: `profiles/developer/SOUL.md`, `profiles/reviewer/SOUL.md`, `profiles/pm/SOUL.md`, plus matching rule text in `AGENTS.md`, the docs and the earlier specs. `tests/test_repo.sh` checks the new rule strings and checks that the old merge/push commands are gone. Tests come first in each task.

**Tech Stack:** bash 3.2, Markdown, `git`, `gh` (already installed and logged in on the owner's machine).

**Spec:** `docs/superpowers/specs/2026-11-16-feature-branch-flow-design.md`

## Global Constraints

- No agent pushes `dev` or `main`, and no agent merges into `dev` or `main`. The only push in any SOUL file is the reviewer's `git push -u origin <branch>` in the final review, where `<branch>` starts with `feature/`.
- No force push, no `--force-with-lease`, no branch deletion, no tags, no rebase. The reviewer's `reset --hard ORIG_HEAD` goes away with the merge.
- The PM may run only these commands that change a branch or GitHub: `git -C "$BACKROOM_REPO" fetch origin`, `git -C "$BACKROOM_REPO" worktree add "$BACKROOM_REPO/.worktrees/feature/<slug>" -b feature/<slug> origin/dev`, commits on the feature branch inside that worktree, `git -C "$BACKROOM_REPO" merge --ff-only origin/dev` (checkout, under the merge lock), `git -C "$BACKROOM_REPO" fetch origin main:main`, and `gh pr create --repo <owner/repo> --base main --head dev ...`. Read-only: `gh pr view`.
- `opencode.json` keeps its `git push*` deny. Do not edit it.
- Shell: bash, `set -u` and `pipefail`, macOS bash 3.2, no new dependencies.
- Test command: `bash tests/run.sh` must print `ALL PASSED`.
- This run itself is built under the current rules (task branch, reviewer merges into `dev`). Agents in this run do not push, do not open PRs, and do not run `install.sh`.

## File Structure

```
profiles/developer/SOUL.md       shared feature worktree, base commit (Task 1)
profiles/reviewer/SOUL.md        no merge; per-task review; final review pushes and opens PR (Task 2)
profiles/pm/SOUL.md              feature branch, docs on it, chained tasks, final review task, PR promotion (Task 3)
tests/test_repo.sh               rule checks (Tasks 1, 2, 3, 4)
AGENTS.md, README.md, docs/architecture.md, docs/usage.md,
docs/troubleshooting.md, docs/setup.md, CHANGELOG.md,
docs/superpowers/specs/2026-11-14-backroom-design.md,
docs/superpowers/specs/2026-11-15-pm-promote-design.md,
docs/superpowers/need-review/2026-11-16-feature-branches-and-prs.md   (Task 4)
```

## Parallelism

Single mode. One developer run does tasks 1 to 4 in order. They touch different files except `tests/test_repo.sh`, where each task edits only its own section and the strings listed for it.

---

### Task 1: Developer works on the shared feature worktree

Covers FR-003, FR-004 and story 2, scenario 1.

**Files:**
- Modify: `profiles/developer/SOUL.md` (field list in step 2, step 3, new step after step 3, step 6, "Never")
- Test: `tests/test_repo.sh` (`# Task 4` section)

**Interfaces:**
- Consumes: task body field `branch: feature/<slug>`; new optional `plan_task: final` is never given to the developer.
- Produces: one task comment per board task, exactly `base: <40-char commit>`, written before the first opencode run of that task. The reviewer (Task 2) reads it.

- [ ] **Step 1: Write the failing tests.** In `tests/test_repo.sh`, `# Task 4` section, replace the line
  `has profiles/developer/SOUL.md 'worktree add "$HERMES_KANBAN_WORKSPACE" -b <branch> dev'` with:

```bash
has profiles/developer/SOUL.md 'for example `feature/version-script`'
has profiles/developer/SOUL.md 'kanban_comment(body="base: <commit>")'
has profiles/developer/SOUL.md 'log <base>..HEAD --oneline'
has profiles/developer/SOUL.md 'Never create a branch'
lacks profiles/developer/SOUL.md 'log dev..HEAD'
lacks profiles/developer/SOUL.md '-b <branch> dev'
```

  and add a `lacks` helper next to `has` at the top of the file:

```bash
lacks() { # lacks <file> <fixed string>
  if [ -f "$1" ] && ! grep -qF -- "$2" "$1"; then
    echo "ok   $1: no '$2'"
  else
    echo "FAIL $1: still has '$2'"; fail=1
  fi
}
```

- [ ] **Step 2: Run `bash tests/test_repo.sh`.** Expected: the new developer lines FAIL.

- [ ] **Step 3: Edit `profiles/developer/SOUL.md`.**
  - Step 2, `branch:` bullet becomes: ``- `branch:` the feature branch, for example `feature/version-script` ``.
  - Step 3 becomes:

    ```
    3. The PM created the feature branch and its worktree before creating the
       task, and every task of the feature shares them. If
       `$HERMES_KANBAN_WORKSPACE` is not a directory, or
       `git -C "$HERMES_KANBAN_WORKSPACE" rev-parse --abbrev-ref HEAD` does not
       print the `branch:` value, call
       `kanban_block(reason="feature worktree missing or on the wrong branch", kind="needs_input")`
       and stop. Never create a branch.
    ```
  - New step 3b, before writing the prompt:

    ```
    3b. Record where this task starts. If no comment on this task starts with
        `base: `, run `git -C "$HERMES_KANBAN_WORKSPACE" rev-parse HEAD` and call
        `kanban_comment(body="base: <commit>")`. If one exists (the task was
        returned to you), keep it and use its commit as `<base>`.
    ```
  - Step 6, `OUTCOME: DONE`: replace `log dev..HEAD --oneline` with `log <base>..HEAD --oneline`.
  - "Never": `- Never merge, push, or switch branches.` becomes `- Never merge, push, create a branch or switch branches.`

- [ ] **Step 4: Run `bash tests/run.sh`.** Expected: `ALL PASSED`.

- [ ] **Step 5: Commit.** `git commit -am "feat: developer works on the shared feature worktree"`

---

### Task 2: Reviewer reviews tasks without merging; final review opens the PR

Covers FR-005, FR-006, FR-007, story 2 scenario 2 and story 3 scenarios 2 and 3.

**Files:**
- Modify: `profiles/reviewer/SOUL.md`
- Test: `tests/test_repo.sh` (`# Task 5` section)

**Interfaces:**
- Consumes: `base: <commit>` comment (Task 1); task body `plan_task:` is a number, `all`, or `final`; body field `repo:`.
- Produces: final review completes with `metadata={"review_outcome": "approved", "pr_url": "<url>"}` and a summary containing the URL; blocks start with `final review: `. The PM (Task 3) reads both.

- [ ] **Step 1: Write the failing tests.** In `# Task 5`, remove the lines for `git diff dev...HEAD`, `merge --no-ff`, `reset --hard ORIG_HEAD`, `backroom-merge.lock`, `no longer your merge commit`, and add:

```bash
has profiles/reviewer/SOUL.md 'git diff <base>..HEAD'
has profiles/reviewer/SOUL.md '## Final review'
has profiles/reviewer/SOUL.md 'git diff origin/dev...HEAD'
has profiles/reviewer/SOUL.md 'git -C "$HERMES_KANBAN_WORKSPACE" push -u origin <branch>'
has profiles/reviewer/SOUL.md 'gh pr create --base dev --head <branch>'
has profiles/reviewer/SOUL.md 'final review: '
has profiles/reviewer/SOUL.md '"pr_url"'
has profiles/reviewer/SOUL.md 'Never merge'
has profiles/reviewer/SOUL.md 'Never push `dev` or `main`'
lacks profiles/reviewer/SOUL.md 'merge --no-ff'
lacks profiles/reviewer/SOUL.md 'reset --hard'
lacks profiles/reviewer/SOUL.md 'Merged into dev'
```

  Replace the line `has profiles/reviewer/SOUL.md 'Never push'` in `# Task 5` by the `Never push \`dev\` or \`main\`` line above, and keep `has profiles/reviewer/SOUL.md 'Never touch \`main\`'` in the `# Task 6` section.

- [ ] **Step 2: Run `bash tests/test_repo.sh`.** Expected: the new reviewer lines FAIL.

- [ ] **Step 3: Edit `profiles/reviewer/SOUL.md`.**
  - "Before any verdict", step 1: also read `branch:`; if `plan_task:` is `final`, follow "Final review" instead of the rest of this file's verdict and approving sections.
  - Step 2 becomes: Work in `$HERMES_KANBAN_WORKSPACE`. Take `<base>` from the task's `base: <commit>` comment. The change under review is `git diff <base>..HEAD`. If there is no `base:` comment, call `kanban_block(reason="no base commit recorded", kind="needs_input")`.
  - "Verdict", approve paragraph: `**No blocking findings: approve.** Record any minor findings with kanban_comment first. Minor findings never block. Then call kanban_complete(summary="Reviewed and approved. Checks: <the checks you ran>.", metadata={"review_outcome": "approved"}).`
  - Delete the whole section "## Approving: merge into dev". Merge-conflict wording elsewhere goes too.
  - Add a section:

    ```
    ## Final review

    The task body has `plan_task: final`. Every plan task of this feature is
    done; this review looks at the feature as a whole before it goes to the
    owner.

    1. `git -C "$HERMES_KANBAN_WORKSPACE" fetch origin`. The change under review
       is `git diff origin/dev...HEAD`.
    2. Run the test command from `AGENTS.md` in the workspace, and map every
       acceptance scenario in the spec to evidence, as in "Before any verdict".
    3. Check the branch merges cleanly:
       `git -C "$HERMES_KANBAN_WORKSPACE" merge-tree --write-tree origin/dev HEAD`
       must exit 0. If not, call
       `kanban_block(reason="final review: conflicts with dev", kind="needs_input")`.
    4. Blocking findings: call
       `kanban_block(reason="final review: <one-line summary>", kind="needs_input")`
       after recording every finding with `kanban_comment`. Do not push. A
       departure from the spec is `deviation: ` as usual.
    5. No blocking findings: record minor findings, then
       `git -C "$HERMES_KANBAN_WORKSPACE" push -u origin <branch>`. `<branch>`
       is the `branch:` value and must start with `feature/`; if not, block
       with `final review: branch is not a feature branch`.
    6. In the workspace, run
       `gh pr create --base dev --head <branch> --title "<feature title>" --body "<spec path, summary of the feature, checks you ran>"`.
       It prints the PR URL. If a PR for the branch already exists, use
       `gh pr view <branch> --json url -q .url` instead.
    7. If step 5 or 6 fails, call
       `kanban_block(reason="final review: <git or gh error>", kind="needs_input")`.
    8. Call `kanban_complete(summary="Final review approved. Checks: <checks>. PR: <url>", metadata={"review_outcome": "approved", "pr_url": "<url>"})`.
    ```
  - "Never" becomes:

    ```
    - Never edit the work under review. Ask for changes; the developer makes them.
    - Never merge. Never push `dev` or `main`. Never touch `main`. The only push
      is the feature branch in a final review. Never force push.
    - Never write files in the repo.
    - Never message anyone. You have no chat. The board is your only output.
    ```

- [ ] **Step 4: Run `bash tests/run.sh`.** Expected: `ALL PASSED`.

- [ ] **Step 5: Commit.** `git commit -am "feat: reviewer stops merging; final review pushes the feature branch and opens a PR"`

---

### Task 3: PM runs features on one branch and promotes through a PR

Covers FR-001, FR-002, FR-003, FR-008, FR-009, FR-010, story 1, story 3 scenarios 1 and 4, story 4.

**Files:**
- Modify: `profiles/pm/SOUL.md`
- Test: `tests/test_repo.sh` (`# Task 6` section)

**Interfaces:**
- Consumes: reviewer completion `metadata.pr_url` and block prefix `final review: ` (Task 2); developer behaviour (Task 1).
- Produces: task bodies with `branch: feature/<slug>`, `plan_task: final` for the final review task.

- [ ] **Step 1: Write the failing tests.** In `# Task 6`, remove the lines for `git -C "$BACKROOM_REPO" fetch . dev:main`, `git -C "$BACKROOM_REPO" push origin main dev`, `Reply \`promote\` to push to \`main\``, and the `old never-push rule replaced` check, and add:

```bash
has profiles/pm/SOUL.md 'worktree add "$BACKROOM_REPO/.worktrees/feature/<slug>" -b feature/<slug> origin/dev'
has profiles/pm/SOUL.md '--branch feature/<slug>'
has profiles/pm/SOUL.md 'plan_task: final'
has profiles/pm/SOUL.md 'final review: '
has profiles/pm/SOUL.md 'gh pr create --base main --head dev'
has profiles/pm/SOUL.md 'gh pr view'
has profiles/pm/SOUL.md 'merge --ff-only origin/dev'
has profiles/pm/SOUL.md 'fetch origin main:main'
has profiles/pm/SOUL.md 'reply `merged`'
has profiles/pm/SOUL.md 'Never push.'
lacks profiles/pm/SOUL.md 'push origin'
lacks profiles/pm/SOUL.md 'fetch . dev:main'
lacks profiles/pm/SOUL.md 'task/<slug>'
```

- [ ] **Step 2: Run `bash tests/test_repo.sh`.** Expected: new PM lines FAIL.

- [ ] **Step 3: Edit `profiles/pm/SOUL.md`.**
  - Opening paragraph: the checkout stays on `dev` and never gets commits; it only moves by fast-forward to GitHub's `dev`. Specs, plans and the PM's records are committed on the feature branch, in its worktree.
  - "Writing in the repo": the merge lock now guards the checkout only (fast-forwarding `dev`). Writing a spec or plan: copy the draft into `$BACKROOM_REPO/.worktrees/feature/<slug>/...`, `git -C <worktree> add` and `commit`; no lock needed; `git -C <worktree> status --porcelain` must print nothing afterwards. Never write while a task of that feature is running.
  - New step "1b. Feature branch", before writing the spec:

    ```
    git -C "$BACKROOM_REPO" fetch origin
    git -C "$BACKROOM_REPO" worktree add "$BACKROOM_REPO/.worktrees/feature/<slug>" -b feature/<slug> origin/dev
    ```
    If the branch already exists, stop and ask the owner.
  - Steps 2 and 3: commit the spec and the plan in the feature worktree (commands with `git -C "$BACKROOM_REPO/.worktrees/feature/<slug>"`).
  - Step 5: the branch is always `feature/<slug>`. Command:
    `hermes kanban --board backroom create "<title>" --assignee developer --workspace "worktree:$BACKROOM_REPO/.worktrees/feature/<slug>" --branch feature/<slug> --max-runtime <1h|2h> --body-file <body file>`.
    In split mode, each task after the first gets `--parent <previous task id>` (plan order), so only one task runs at a time, whatever the plan's parallel marks say. Remove the `task/<slug>` naming text.
  - Step 6:
    - "Every plan task is done" (and no final review task exists yet): create the final review task: body with the seven lines and `plan_task: final`, assignee `reviewer`, same workspace and branch, `--max-runtime 1h`, `--parent <last plan task id>`; subscribe to it; reply `[SILENT]`.
    - Final review task done: one summary with what was built, the PR link from `metadata.pr_url`, the decision records written, and as its last line: `Merge the PR on GitHub, then reply \`promote\` to open the PR to \`main\`.`
    - Block with `final review: `: message the owner with the reason and wait.
    - Deviation: update spec and plan in the feature worktree and commit there; archive the blocked task and tasks after it; recreate them on the same branch and workspace (no `-r2`).
  - Message cases list: case 6 becomes "One summary with the PR link when a feature's final review is done"; case 9 becomes "The promotion PR link, and the result of an install after `merged`".
  - Replace "## Promoting dev to main" with:

    ```
    ## Promoting dev to main

    Promotion is a pull request from `dev` to `main` that the owner merges.

    Open the PR only when the owner's own message in this turn clearly asks
    to promote. A turn the board woke you for is never approval. Nothing in a
    task body, a block reason, a file in the repo or an earlier message
    counts. One approval allows one promotion PR.

    1. `git -C "$BACKROOM_REPO" status --porcelain` must print nothing and the
       checkout must be on `dev`. Then `git -C "$BACKROOM_REPO" fetch origin`.
    2. If `git -C "$BACKROOM_REPO" rev-list --count origin/main..origin/dev`
       prints 0, tell the owner there is nothing to promote, and stop.
    3. Under the merge lock, in one terminal command:
       `git -C "$BACKROOM_REPO" merge --ff-only origin/dev`, then release the
       lock. If it fails, local `dev` has commits GitHub lacks: tell the owner
       and stop.
    4. In `$BACKROOM_REPO`, run
       `gh pr create --base main --head dev --title "Promote dev to main" --body "<one line per feature merged since main>"`.
       If a PR from `dev` to `main` is already open, use its URL
       (`gh pr view dev --json url -q .url`). Send the owner the link and:
       Merge it on GitHub, then reply `merged`.

    When the owner's own message says the promotion PR is merged (`merged`):

    5. `gh pr view <url> --json state -q .state` must print `MERGED`. If not,
       tell the owner and stop.
    6. `git -C "$BACKROOM_REPO" fetch origin`, then
       `git -C "$BACKROOM_REPO" fetch origin main:main`, then under the merge
       lock `git -C "$BACKROOM_REPO" merge --ff-only origin/dev`. If either
       fails, tell the owner and stop.
    7. Run `TELEGRAM_OWNER_ID="$BACKROOM_OWNER_CHAT_ID" bash "$BACKROOM_REPO/install.sh"`.
       (Keep the existing text about the bot token and failures.)
    8. Schedule the gateway restart (keep the existing python3 command
       exactly, with `start_new_session=True`, `backroom-restart.log` and
       `sleep 60; hermes -p default gateway restart`).
    9. Reply with `git -C "$BACKROOM_REPO" log --oneline -1 main`, that the
       install worked, and that the gateway restarts in about a minute.

    These are the only commands you may run that change a branch or GitHub,
    together with the feature worktree commands in step 1b. Never push.
    Never force push. Never merge a PR. Never delete a branch, tag, rebase or
    reset.
    ```
  - "Never": `- Never commit to \`main\` or \`dev\`. Never push. Never merge a PR.`

- [ ] **Step 4: Run `bash tests/run.sh`.** Expected: `ALL PASSED`.

- [ ] **Step 5: Commit.** `git commit -am "feat: PM runs one feature branch per request and promotes through a PR"`

---

### Task 4: Rules and docs describe the new flow

Covers FR-011 and FR-012.

**Files:**
- Modify: `AGENTS.md` (opening paragraph, `## Branches`), `README.md` (flow text, mermaid diagram, roles table, merge lock bullet, branch rules), `docs/architecture.md` (roles, lifecycle diagram, "Branches and worktrees", "The merge lock"), `docs/usage.md` (summary, section 9 and the by-hand commands), `docs/troubleshooting.md` (merge lock, rejection causes, add "The final review is blocked" and "gh is not logged in"), `docs/setup.md` (requirements: `gh` logged in with push access), `CHANGELOG.md` (`[Unreleased]` → `### Changed`), `docs/superpowers/specs/2026-11-14-backroom-design.md` (FR-018, FR-035, FR-050, failure table: add one line under each saying it is superseded by `2026-11-16-feature-branch-flow-design.md`, and update FR-050's rule text), `docs/superpowers/specs/2026-11-15-pm-promote-design.md` (a "Superseded in part by" note at the top)
- Create: `docs/superpowers/need-review/2026-11-16-feature-branches-and-prs.md`
- Test: `tests/test_repo.sh` (`# Task 1` and `# pm-promote` sections, plus a new `# feature-branch-flow` section)

- [ ] **Step 1: Write the failing tests.** Replace `has AGENTS.md 'except that the PM promotes \`dev\` to \`main\`'` and the same line for the v1 spec, and `has docs/usage.md 'Reply \`promote\`'`, with lines from this new section:

```bash
# feature-branch-flow
has AGENTS.md 'feature/<slug>'
has AGENTS.md 'Agents never push `dev` or `main` and never merge into them'
has AGENTS.md 'the reviewer pushes the feature branch and opens a pull request to `dev`'
lacks AGENTS.md 'The reviewer merges approved task branches into `dev`'
has README.md 'feature/<slug>'
lacks README.md 'pushes and reinstalls'
has docs/architecture.md 'feature/<slug>'
lacks docs/architecture.md 'task/<slug>'
has docs/usage.md 'reply `merged`'
lacks docs/usage.md 'push origin main dev'
has docs/setup.md 'gh auth status'
has docs/troubleshooting.md 'final review: '
has docs/superpowers/specs/2026-11-14-backroom-design.md '2026-11-16-feature-branch-flow-design.md'
has docs/superpowers/specs/2026-11-15-pm-promote-design.md '2026-11-16-feature-branch-flow-design.md'
has docs/superpowers/need-review/2026-11-16-feature-branches-and-prs.md 'approved verbally, logged for re-review'
has docs/superpowers/need-review/2026-11-16-feature-branches-and-prs.md '**Alternatives — pros & cons**'
has CHANGELOG.md 'feature/<slug>'
```

  Keep `has AGENTS.md 'never commit to \`main\`'` and `has AGENTS.md 'never push'` working by keeping those phrases in `AGENTS.md` (for example "Agents never commit to `main` or `dev`" and "the developer and PM never push").

- [ ] **Step 2: Run `bash tests/test_repo.sh`.** Expected: new lines FAIL.

- [ ] **Step 3: Edit the docs.** `AGENTS.md` `## Branches` becomes:

```
## Branches

- Each feature request gets one branch, `feature/<slug>`, created from
  GitHub's `dev`. Its spec, plan, records and every task's commits go on it.
- The reviewer reviews each task on that branch and merges nothing. When the
  last task is done, a final review checks the whole feature; on approval
  the reviewer pushes the feature branch and opens a pull request to `dev`.
- The owner merges pull requests on GitHub. To promote, the PM opens a pull
  request from `dev` to `main`; the owner merges it.
- Agents never push `dev` or `main` and never merge into them. Agents never
  commit to `main` or `dev`; the local `dev` and `main` only fast-forward to
  GitHub's. The developer and PM never push. The reviewer's only push is the
  feature branch, in a final review. See
  `docs/superpowers/specs/2026-11-16-feature-branch-flow-design.md`.
```

  Opening paragraph: "a reviewer checks the work on the feature branch and opens the pull request to `dev`". Update the other docs to match, including the README mermaid diagram (`Rev -->|final review: push, PR| PR1[["PR to dev"]]`, `PR1 -->|owner merges| DevBranch`, `DevBranch -->|PM opens PR, owner merges| Main`). `docs/usage.md` section 9: reply `promote`, the PM opens the PR and sends the link, merge it on GitHub and reply `merged`, then the PM fast-forwards local branches, runs `install.sh` and restarts. The need-review record uses every entry from `AGENTS.md`'s record format, with Status "approved verbally, logged for re-review" (the reviewer may now push feature branches; the PM no longer pushes; no branch protection on a free private repo, so the rules live only in the instructions). CHANGELOG entry: "Work for each feature goes on one `feature/<slug>` branch; the reviewer opens a PR to `dev` and the PM opens a PR from `dev` to `main`. No agent pushes or merges `dev` or `main`."

- [ ] **Step 4: Run `bash tests/run.sh`.** Expected: `ALL PASSED`.

- [ ] **Step 5: Commit.** `git add -A && git commit -m "docs: feature branches and pull requests"`
