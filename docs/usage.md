# Usage

This is the owner's guide: what you do, and what the PM does, from a feature
request to a change on `main`. You talk only to the PM bot on Telegram. The
developer and the reviewer never message you.

Backroom keeps one bot per project. Each project has its own bot, its own chat, its own board and its own developer and reviewer, so a request to the `shop` bot only ever touches the `shop` repo and the `shop` board. Everything below happens in the chat of the project you are working on. To add a project, see [setup](setup.md#add-another-project).

## 1. Ask for a feature

Message the project's PM bot in plain language, for example *Add a script that prints the version*. The PM never writes code. It starts the design process.

If the project has no `AGENTS.md` with a test command, the PM asks for the test command as one design question and makes adding `AGENTS.md` the first task of the plan.

## 2. Answer design questions

The PM asks at most 10 questions per feature, one per message, each with options and a recommendation. It asks only when your answer would change the design or the tests; smaller choices it decides itself and writes under Assumptions in the spec. There is no timeout: reply when you are ready.

## 3. Approve the spec

The PM writes the spec to `docs/superpowers/specs/YYYY-MM-DD-<slug>-design.md`, commits it on the feature branch `feature/<slug>`, and sends you a short summary and the file path. Reply yes to approve, or say what to change; it edits the spec and asks again. The plan needs no approval from you.

## 4. The mode and model question

Once per plan the PM sends one message in this shape:

> Plan ready: N tasks. Mode: single|split. Developer: cliproxy/claude-sonnet-5-5. Reviewer: gpt-6.1-sol. Reply to change any of these. I start in 3 minutes.

Tap **Go as proposed** to start at once, or reply to change the mode or a model. If you do not answer, the PM uses what it proposed after 3 minutes (the question times out after 180 seconds).

- **single**: the plan has 5 tasks or fewer and should fit one 2-hour run. One developer run builds everything, then one review.
- **split**: each plan task is built and reviewed on its own, with a 1-hour cap per task.

### Using a Claude Code developer in Hermes

To have the developer code through Claude Code instead of opencode, put the `claude-code/` prefix on the developer model in your reply, for example `Developer: claude-code/opus`. Everything after the prefix (`opus`, `sonnet` or a full model id) goes to `claude --model` unchanged. The board, the PM and the reviewer work as before; only the developer's runner changes (`run-claude.sh` instead of `run-opencode.sh`). Claude Code runs under the same limits as opencode: it cannot push, use `sudo`, run `rm -rf /` or `rm -rf ~`, or touch `~/.ssh` and `~/.hermes`. `claude` must be installed and logged in on the machine.

## 5. Work runs silently

The PM sends one line, such as `Started: 1 task, single mode.` After that you hear nothing while the developer builds and the reviewer reviews. To look at progress at any time, send:

```text
/kanban list
```

## 6. When the PM pings you

The PM messages you only in these cases:

1. A design question.
2. Asking for approval of a spec.
3. The mode and model question.
4. A plan that cannot be made to fit the approved spec.
5. A blocked task.
6. One summary with the pull request link when the feature's final review is done.
7. One line confirming that the tasks were created.
8. A short answer when you ask it something.
9. The promotion pull request link, and the result of the install after you reply `merged`.

## 7. Deviations and blocked tasks

A task is blocked when:

- **Deviation.** The work cannot be done without changing scope, a public interface, the data model, adding a dependency, or adding or dropping plan tasks. The PM writes a record in `docs/superpowers/need-review/`, tells you what departs from the spec, gives options and a recommendation. When you decide, it updates the spec and plan, archives the blocked task and its dependents, and creates replacements.
- **Failed twice.** The developer's run failed two times.
- **Rejected three times.** The reviewer rejected the same task three times.
- **Final review.** The final review found blocking problems or could not push or open the pull request. The reason starts with `final review:`.

For the last two the PM tells you which task failed and what went wrong, then waits for your instructions. See [troubleshooting](troubleshooting.md).

## 8. The final summary

When every task is done, the reviewer reviews the whole feature, pushes `feature/<slug>` and opens a pull request to `dev`. The PM then sends one summary: what was built, the pull request link, the decision records written during the work. It ends with "Merge the PR on GitHub, then reply `promote` to open the PR to `main`". Merge the pull request on GitHub.

## 9. Promote `dev` to `main`

Agents never push `dev` or `main`. Promotion is a pull request that you merge. Reply `promote` (or any message that clearly asks for it). Only your own message counts; a board event or a task's text never does, and one reply covers one promotion pull request.

This works in every project's chat, in that project's repo. The PM fast-forwards local `dev` to GitHub's, opens a pull request from `dev` to `main` and sends you the link. Merge it on GitHub and reply `merged`. The PM checks that it is merged, fast-forwards local `main` and `dev` to GitHub's and tells you the new `main` commit.

- In the `backroom` chat, the PM then also runs `install.sh` with no flags, which updates every project's team, tells you the install result and restarts the gateway about a minute later. If any task is running on any project's board, it does not restart; it tells you which tasks, and restarts only after you reply `merged` again once they are done.
- In any other project's chat, the PM does not run the installer or restart the gateway. Only Backroom's own promotion changes the teams.

If a step fails, the PM tells you which one and waits for you to ask again. If `main` already contains `dev`, it says there is nothing to promote. If you reply `merged` while the pull request is still open, it says so and does nothing else.

To promote by hand instead, open the pull request yourself:

```bash
gh pr create --repo <owner/repo> --base main --head dev
```

If the change touched Backroom itself, run `./install.sh` again afterwards (see [setup](setup.md)).

## Backroom in a Claude Code session

A project installed with `--target claude` or `both` (see [setup](setup.md#hermes-claude-code-or-both)) runs with no Hermes and no Telegram. Start a session in the project repo:

```bash
backroom-claude <repo>
```

With no path, `backroom-claude` uses the repo you are in: run it from the repo, from any folder inside it, or from a feature worktree (it starts in the main checkout). Outside a git repo it says so and starts nothing.

The session is the PM. It stops without starting Claude Code if the path is not a git repo, the repo has no `dev` branch, or the repo's checkout is not on `dev` (run `git checkout dev` in the repo, then start again). The flow is the one above, in the session instead of in Telegram:

- The PM asks design questions, writes the spec and plan on `feature/<slug>`, and asks the mode and model question in the chat (for example developer `sonnet`, reviewer `opus`). It waits for your answer; there is no 3-minute timer.
- It runs each plan task, one at a time, through the `backroom-developer` subagent, and has each one checked by the `backroom-reviewer` subagent. It retries a failed developer run once and stops after a second failure, and stops when the reviewer rejects a task three times. A deviation gets a need-review record and waits for you, as in Hermes.
- After the last task, the reviewer reviews the whole feature. On approval the PM writes the pull request's title and body to `${TMPDIR:-/tmp}/backroom-pr-<slug>.md` and opens the pull request.

### From plain `claude`: `/backroom:pm`

If the plugin is in Claude Code, from `./install.sh --global` (every repo) or from a repo install of a `claude` or `both` project (see [setup](setup.md#global-or-repo-install)), you can start the PM from a plain `claude` session in the project repo:

```text
/backroom:pm [your first request]
```

Text after the command is your first message. In a repo that is not a registered `claude` or `both` project, the command says so, names the `install.sh` command, and does nothing else. Plain `claude` keeps your own permission settings, so Claude Code asks before many commands; `backroom-claude` is the hands-off way. The only command the plugin lets run without a prompt is its read-only project check.

### Pushes

In a session, Backroom's guard lets a push run only when the command is exactly one of these forms, run by itself from the project folder. It gives no decision for them, so Claude Code's normal rules apply: in `backroom-claude` they run with no prompt; in plain `claude` your own permission settings decide.

- `git push -u origin <branch>`, `git push --set-upstream origin <branch>` or `git push origin <branch>`, where `<branch>` is a plain name (letters, digits, `.`, `_`, `/`, `-`), not `main`, `dev` or `HEAD`, and the repo has no `remote.origin.push` or `remote.origin.mirror` setting.
- `backroom-claude --open-pr <slug>`: it pushes from inside the launcher, where no hook can see the `git push`, so the guard checks the command itself.

Every other push is blocked, and the reason lists these forms. That includes a bare `git push`, because git settings (`branch.<name>.pushRemote`, `remote.pushDefault`, a remote's `push` setting) can send it to another remote and branch, so name the branch. It also includes force pushes, `--mirror`, `--all`, deleting a branch, any push to `main` or `dev`, a push with a variable, a quote, `;`, `&&`, `|`, a line continuation or a branch switch in the same command, and `git -C`, `--git-dir`, `--work-tree`, `$(...)`, `eval`, `bash -c` or `xargs`. The guard also blocks any shell command that mentions `push` other than the allowed forms, even spelled with quotes or backslashes (a commit message, `grep push`), so agents use the Grep and Read tools for searching; reword the command. The Hermes developer's headless runs still cannot push at all.

When the final review is approved, the PM opens the pull request itself, with no question to you. It runs this, from the repo:

```bash
backroom-claude --open-pr <slug>
```

It checks that the slug is a plain feature name (not `dev` or `main`), that `.worktrees/feature/<slug>` is on `feature/<slug>` with nothing uncommitted, and that the PR file exists. Then it runs `git push -u origin feature/<slug>` (no force, no other branch) and opens a pull request to `dev` with the file's title and body, or reuses an open one, and prints the link. If a check or a command fails it says why and stops, and the PM sends you the output.

The guard is a safety net for agent mistakes, not a sandbox, and a push with no prompt reaches GitHub with no human step. Turn on GitHub branch protection for `main` and `dev` (see [setup](setup.md#protect-main-and-dev-on-github)); that is the hard stop.

Merge the pull request on GitHub, then reply `promote` in the session. The PM opens the pull request from `dev` to `main`; merge it and reply `merged`. The PM fast-forwards `dev` and `main` and reports the new `main` commit. It never runs `install.sh` and restarts nothing.

## The Claude kit

The plugin also has `/backroom:*` commands you run yourself in Claude Code, one step at a time, instead of handing a feature to the PM. They work in any repo where the plugin is installed: every repo after `./install.sh --global`, or one repo after a repo install (see [setup](setup.md#global-or-repo-install)). Run them in this order:

1. `/backroom:init`: finds the test command and writes `AGENTS.md` (`## Tests`, `## Branches`, `## Conventions`, `## Records`, `## Models`), an empty `GLOSSARY.md` and `docs/tasks/`. In a repo that has `AGENTS.md`, it adds only missing sections.
2. `/backroom:design <request>`: plays the request back to you, creates `feature/<slug>` and its worktree from `origin/dev`, asks the open decisions in numbered rounds (each with a recommendation; "yes" accepts), and writes `docs/tasks/<slug>/spec.md` for you to approve.
3. `/backroom:plan <slug>`: writes `docs/tasks/<slug>/plan.md`, interfaces first, then vertical-slice tasks. One reviewer then tries to break the plan before any code exists (what is left behind when a later step fails, runs twice or is killed). Plain corrections go into the plan; you are asked only about findings that change scope, behaviour, an interface or the data model. It asks no approval of the plan itself.
4. `/backroom:build <slug>`: one `backroom-kit-builder` subagent builds every task in order. A fresh builder then runs the `backroom-kit-deslop` skill over the branch diff (code only), reruns the tests and commits `refactor: deslop <slug>`; if it fails, its edits are dropped and you see `deslop skipped: <reason>`. Then the build runs the review and fixes blocking findings once. A deviation writes `docs/tasks/<slug>/need-review/` and asks you.
5. `/backroom:review <slug>`: the Spec, Standards and Break-it reviewers run in parallel on `origin/dev...HEAD` and write `docs/tasks/<slug>/review.md`, ending in `VERDICT: PASS` or `VERDICT: BLOCKING <n>`. After a fix, `/backroom:review <slug> --recheck` starts one reviewer (the `review-break-it` model) on the fixes only: it reruns the earlier findings, looks for other paths to the same failure and for new problems. It runs the full review instead when the changes since the last full review pass 300 lines of code or touch the spec, a public interface, the data model or a dependency.
6. `/backroom:e2e` (optional): sets up end-to-end tests and adds `e2e: <command>` under `## Tests`. `/backroom:e2e <slug>` adds one test per acceptance scenario; `/backroom:e2e maintain` fixes drift. Without an `e2e:` line, build and review skip e2e and say so.
7. `/backroom:ship <slug>`: after a passing review, pushes the feature branch with `git push -u origin <branch>`, opens the pull request to `dev` and stops. It merges the pull request (`gh pr merge <url> --merge`) only when you ask it to in the session, and only when every check passed. It never touches `main`.

### Run the steps in one go

`/backroom:flow [<slug>]` does steps 3 to 5 for you. Run it once you have answered the design questions, or at any later point. With no slug it takes the feature being designed in the session, else the current branch's. Running it approves the spec: it asks any design question still open, then nothing more unless it has to stop.

- **Where it starts:** at the first thing missing (the spec, the plan, the plan review or the build), or at a fix or a new review when there is already a `review.md`. It tells you which. It needs a clean working tree.
- **Review and fix:** at most 5 rounds, one review each. After a blocking review, a fresh builder fixes exactly the blocking findings, and the next round checks the fixes. Minor findings are reported, not fixed.
- **When it stops:** the review passes; round 5 still blocks; the same finding is open after two fixes; a builder fails twice; a reviewer crashes twice; or a decision needs you.
- **Decisions:** it takes the option it would have recommended and records it in `docs/tasks/<slug>/need-review/`; the final report lists every record. It asks you when a decision goes against your answers or the spec, adds a dependency, risks losing data or weakens security. That record says `Waiting for the owner` until you answer.

After a stop, run it again to carry on, with 5 new rounds. It never pushes, merges or opens a pull request: after a pass, run `/backroom:ship <slug>`.

### Models

`/backroom:init` writes these defaults in `AGENTS.md`:

```markdown
## Models

- build: opus
- review-plan: cliproxy/gpt-6.2-sol
- review-spec: cliproxy/gpt-6.2-sol
- review-standards: opus
- review-break-it: cliproxy/gpt-6.2-sol
```

Edit a line to change a model. A Claude name (`opus`, `sonnet`, `haiku`, `inherit`) runs as a Claude Code subagent. Any `provider/model` value runs that reviewer through opencode (`backroom-kit-review`), so it must be a model `opencode models` lists. `build:` must be a Claude name. A missing line means `inherit`, the session's own model. `AGENTS.md` files written before `review-plan` existed do not have that line: add it to choose the model.

---

[← Back to README](../README.md)
