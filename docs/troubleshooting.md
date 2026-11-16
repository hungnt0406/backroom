# Troubleshooting

Each problem below is written as a symptom, its cause and the fix. Most of
them are messages the PM sends you when a task is blocked. If your problem is
not here, send `/kanban list` to the PM bot to see the state of every task.

### The merge lock is stuck

The PM tells you the lock at `<path-to-repo>/.git/backroom-merge.lock` is stuck.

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

**Cause:** Usually the default gateway is not running, or the install is out of date. The bot also ignores everyone except the user id you gave the installer.

**Fix:**

1. Restart the gateway: `hermes -p default gateway restart`. If it was never installed: `hermes -p default gateway install && hermes -p default gateway start`.
2. Run `bash tests/check_install.sh` and fix each `FAIL` line, usually by running `./install.sh` again.
3. Check that you are messaging from the account whose id you gave as `TELEGRAM_OWNER_ID`.

### The PM says `install.sh` must be run again

**Cause:** `BACKROOM_REPO` or `BACKROOM_OWNER_CHAT_ID` is empty in the PM's shell. Hermes passes only these two names from the PM's `.env`, and the installer sets them.

**Fix:** Run `./install.sh` with `TELEGRAM_BOT_TOKEN` and `TELEGRAM_OWNER_ID` set, then `hermes -p default gateway restart`. See [setup](setup.md).

### The bot went quiet after a promotion

**Cause:** The gateway restart the PM scheduled about a minute after the promotion failed, so the gateway is not running.

**Fix:** Read `$TMPDIR/backroom-restart.log` (the PM's `TMPDIR`, under `~/.hermes/profiles/pm/cache/scratch`), run `hermes -p default gateway status`, then `hermes -p default gateway restart`.

---

[← Back to README](../README.md)
