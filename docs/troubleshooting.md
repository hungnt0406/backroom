# Troubleshooting

Each problem below is written as a symptom, its cause and the fix. Most of
them are messages the PM sends you when a task is blocked. If your problem is
not here, send `/kanban list` to the project's PM bot to see the state of every task on its board.

### The merge lock is stuck

The PM tells you the lock at `<path-to-repo>/.git/backroom-merge.lock` is stuck. The path is the project's own repo.

**Cause:** The PM took the lock to fast-forward `dev` and did not release it, for example because it was interrupted. It gives up waiting after a while.

**Fix:** Make sure the PM is not in the middle of a promotion. Then remove the lock:

```bash
rmdir <path-to-repo>/.git/backroom-merge.lock
```

Also check that the checkout is a clean `dev`: `git -C <path-to-repo> status --porcelain` prints nothing and the branch is `dev`.

### A task "failed twice"

The block reason starts with `failed twice:`.

**Cause:** The developer's opencode run failed two times: it exited with an error, ended with `OUTCOME: FAILED`, printed no outcome line, or finished without committing its work. A common cause is a developer model that does not exist.

**Fix:** The reason says what failed and names the log path, which starts with `LOG:` in the runner's output. Read the log at that path, fix the cause, then tell the PM what to do; it creates a replacement task rather than retrying the blocked one.

### A run or review ends with `no output for ... s`

**Cause:** opencode went silent and was stopped: a developer run after 30 minutes, a kit review after 10. Often the model hit a usage limit; opencode writes that only to its own log, `~/.local/share/opencode/log/opencode.log`.

**Fix:** Look for `usage_limit` in that log. Wait until the limit resets, or use another model. If your runs have longer quiet steps, raise `BACKROOM_RUN_IDLE` or `BACKROOM_REVIEW_IDLE` (see [setup](setup.md#environment-variables)).

### A task was "rejected three times"

The block reason starts with `rejected three times:`.

**Cause:** The reviewer found blocking problems in three rounds.

**Fix:** Read the reason and the reviewer's comments on the task. Decide whether to change the spec, the plan or the code, and tell the PM. It creates a replacement task on the same feature branch.

### A task timed out

The task is blocked after the runtime cap: 2 hours in single mode, 1 hour per task in split mode.

**Cause:** The opencode run hung or the work was bigger than the cap. A timed-out run counts as a failed run.

**Fix:** Ask the PM to split the work into smaller tasks, or to switch the plan to split mode, then replace the blocked task.

### A `deviation:` block

The PM tells you what departs from the spec and gives options.

**Cause:** The developer or reviewer found that the work needs a change to scope, a public interface, the data model, a new dependency, or tasks added or dropped.

**Fix:** Pick an option. The PM records the case in `docs/superpowers/need-review/`, updates the spec and plan, archives the blocked task and everything that depends on it, and creates replacements. It does not unblock the old task, because its run already read the old spec and plan.

### The final review is blocked

The block reason starts with `final review: `.

**Cause:** The reviewer found blocking problems in the whole feature, the feature branch conflicts with `origin/dev` (`final review: conflicts with dev`), or `git push` or `gh pr create` failed and the reason carries git's or gh's error. No pull request was opened.

**Fix:** Read the reason and the reviewer's comments on the task. For a conflict, tell the PM what to do; the branch must be brought up to date with `dev`. For a push or `gh` error, fix it (see below) and tell the PM to create a new final review task.

### `gh` is not logged in

The final review or a promotion stops with a `gh` error such as "authentication required".

**Cause:** `gh` is not logged in on this machine, or the account cannot push to the repo.

**Fix:** Run `gh auth status`, then `gh auth login` if needed, and check that the account has push access to the repo. Then tell the PM to try again.

### The PM bot does not answer

**Cause:** Usually the default gateway is not running, was not restarted after you added the project, or the install is out of date. The bot also ignores everyone except the user id you gave the installer. There is one gateway for all projects, so if every project's bot is quiet, the gateway is down.

**Fix:**

1. Restart the gateway: `hermes -p default gateway restart`. If it was never installed: `hermes -p default gateway install && hermes -p default gateway start`.
2. Run `bash tests/check_install.sh` and fix each `FAIL` line (each starts with the project's name), usually by running `./install.sh` again.
3. Check that you are messaging from the account whose id you gave as `TELEGRAM_OWNER_ID`.

### The installer says a name or bot token is already used by another project

The last line is `install.sh: project name <name> is already used by <path>` or `install.sh: this bot token is already used by project <name>`. Nothing was changed.

**Cause:** A registered project already has that name, or its PM already has that bot token. Each project needs its own name and its own bot, because two profiles polling one bot would fight over it.

**Fix:** Choose another `--name`, or create a new bot with @BotFather and export its token as `TELEGRAM_BOT_TOKEN`, then run `./install.sh --project <path> --name <name>` again. To update an existing project, give its own name and path, or run `./install.sh` with no flags.

### The installer refuses the project

The last line says `<path> is not a git repo`, `<path> has no github.com origin`, `<path> has no main branch`, `invalid project name`, `is reserved`, or `<path> has uncommitted changes and is not on dev`. Nothing was changed.

**Cause:** The project must be a git repo with a github.com `origin` and a `main` branch (local or on `origin`). The name is 1 to 20 lowercase letters, digits and `-`, starting with a letter; `pm`, `developer`, `reviewer` and `default` are reserved. The installer puts the checkout on `dev` only when the working tree is clean.

**Fix:** Do what the line says: fix the repo or the name, or commit or stash your changes, then run `install.sh` again.

### `install.sh` says `no projects installed`

**Cause:** You ran it with no flags and the registry (`~/.hermes/backroom/projects`) is empty. This also happens before you have migrated from 1.x.

**Fix:** Install a project: `./install.sh --project <path> --name <name>`. To upgrade from 1.x, run `./install.sh --migrate` from a terminal (see [setup](setup.md#upgrading-from-1x)).

### `--migrate` stops

- **`--migrate replaces the profile this agent runs in. Ask the owner to run --migrate from a terminal`**: it was started from inside an agent. Open a terminal yourself and run `./install.sh --migrate` there. An agent never runs it.
- **`task <id> is running`**: a task on the `backroom` board is running. Nothing was changed. Wait until it is done or blocked, then run it again.
- **`already migrated. Nothing was changed`**: the migration finished earlier. Nothing to do.
- **A stop after the profiles were copied**: the old `pm` still has the bot token until the last step, so the current bot keeps working. Fix the error above the last line and run `./install.sh --migrate` again; it skips profiles already copied.
- **`could not subscribe pm-backroom to task <id>`**: the old notification was put back, or the line prints the command that does it. Run that command if shown, fix the error and run `--migrate` again.

If the gateway restart at the end was declined or failed, the migration still finishes and prints `hermes -p default gateway restart`. Run it; the bot is quiet until you do.

### A PM says `install.sh` must be run again

**Cause:** One of `BACKROOM_PROJECT`, `BACKROOM_REPO`, `BACKROOM_HOME`, `BACKROOM_OWNER_CHAT_ID`, `BACKROOM_DEVELOPER_MODEL` or `BACKROOM_REVIEWER_MODEL` is empty in that PM's shell. Hermes passes only these names from the PM's `.env`, and the installer sets them. A PM installed by Backroom 1.x lacks the first and third.

**Fix:** Run `./install.sh` with no flags (it keeps each project's bot and models), then `hermes -p default gateway restart`. If the project was never installed, run it with `--project` and `--name`. See [setup](setup.md).

### The bot went quiet after a promotion

**Cause:** The gateway restart the `backroom` PM scheduled about a minute after the promotion failed, so the gateway is not running. No other project's PM restarts the gateway.

**Fix:** Read `~/.hermes/profiles/pm-backroom/cache/scratch/backroom-restart.log` (the PM's `TMPDIR`; before the migration it was under `pm/`), run `hermes -p default gateway status`, then `hermes -p default gateway restart`.

### The PM did not restart the gateway after `merged`

**Cause:** In the `backroom` chat the PM installs and restarts only when no task is running on any project's board. It told you which tasks are running.

**Fix:** Wait until they are done or blocked, then reply `merged` again in the `backroom` chat.

---

[← Back to README](../README.md)
