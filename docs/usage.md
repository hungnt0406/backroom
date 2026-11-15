# Usage

This is the owner's guide: what you do, and what the PM does, from a feature
request to a change on `main`. You talk only to the PM bot on Telegram. The
developer and the reviewer never message you.

## 1. Ask for a feature

Message the PM bot in plain language, for example *Add a script that prints the version*. The PM never writes code. It starts the design process.

## 2. Answer design questions

The PM asks at most 10 questions per feature, one per message, each with options and a recommendation. It asks only when your answer would change the design or the tests; smaller choices it decides itself and writes under Assumptions in the spec. There is no timeout: reply when you are ready.

## 3. Approve the spec

The PM writes the spec to `docs/superpowers/specs/YYYY-MM-DD-<slug>-design.md`, commits it on `dev`, and sends you a short summary and the file path. Reply yes to approve, or say what to change; it edits the spec and asks again. The plan needs no approval from you.

## 4. The mode and model question

Once per plan the PM sends one message in this shape:

> Plan ready: N tasks. Mode: single|split. Developer: cliproxy/claude-sonnet-5-5. Reviewer: gpt-6.1-sol. Reply to change any of these. I start in 3 minutes.

Tap **Go as proposed** to start at once, or reply to change the mode or a model. If you do not answer, the PM uses what it proposed after 3 minutes (the question times out after 180 seconds).

- **single**: the plan has 5 tasks or fewer and should fit one 2-hour run. One developer run builds everything, then one review.
- **split**: each plan task is built and reviewed on its own, with a 1-hour cap per task.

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
6. One summary when every task in the plan is done.
7. One line confirming that the tasks were created.
8. A short answer when you ask it something.

## 7. Deviations and blocked tasks

A task is blocked when:

- **Deviation.** The work cannot be done without changing scope, a public interface, the data model, adding a dependency, or adding or dropping plan tasks. The PM writes a record in `docs/superpowers/need-review/`, tells you what departs from the spec, gives options and a recommendation. When you decide, it updates the spec and plan, archives the blocked task and its dependents, and creates replacements.
- **Failed twice.** The developer's run failed two times.
- **Rejected three times.** The reviewer rejected the same task three times.

For the last two the PM tells you which task failed and what went wrong, then waits for your instructions. See [troubleshooting](troubleshooting.md).

## 8. The final summary

When every task is done the PM sends one summary: what was built, that it is merged into `dev`, the decision records written during the work. It ends with "Reply `promote` to push to `main`".

## 9. Promote `dev` to `main`

Agents never commit to `main` or push, except that the PM promotes on your say-so. Reply `promote` (or any message that clearly asks for it). Only your own message counts; a board event or a task's text never does, and one reply covers one promotion.

The PM then fast-forwards `main` to `dev`, pushes `main` and `dev`, runs `install.sh`, tells you the new `main` commit and the install result, and restarts the gateway about a minute later. If a step fails, the PM tells you which one and waits for you to ask again. If `main` already equals `dev`, it says there is nothing to promote.

To promote by hand instead:

```bash
git -C <path-to-repo> fetch . dev:main && git -C <path-to-repo> push origin main dev
```

If the change touched Backroom itself, run `./install.sh` again afterwards (see [setup](setup.md)).

---

[← Back to README](../README.md)
