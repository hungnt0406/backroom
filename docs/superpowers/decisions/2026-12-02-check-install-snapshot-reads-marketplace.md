# `check_install.sh --rerun` snapshots the marketplace folder

## Decision

In `tests/check_install.sh`, the `--rerun` snapshot now hashes
`$H/backroom/claude/marketplace` instead of `$H/backroom/claude/plugin`. No
other change to that file in this task.

## Context

Task 4 moves the session plugin from `claude/plugin/` to
`claude/marketplace/backroom/`. The task's file list does not name
`tests/check_install.sh` (Task 6 edits it for the scope check). Left alone,
the "second install.sh run changes nothing" check would hash a folder that no
longer exists and silently stop covering the plugin.

## Options considered

- Leave it for Task 6. The rerun check would be blind to the plugin until then.
- Change the one path now, as chosen.

## Reasoning

One word in a path keeps an existing check working; it is not a new feature.

## Impact

The rerun check covers the whole marketplace folder, including the version
string. It stays stable because the version holds the commit of the install
ref, not a time.

## Next steps

Task 6 adds the scope check to the same file.
