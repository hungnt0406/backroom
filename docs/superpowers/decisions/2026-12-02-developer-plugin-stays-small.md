# The Hermes developer's plugin stays small; only the session plugin gets the command and hook

## Decision

`install.sh` keeps `assemble_plugin` as it was (manifest, agents, Backroom's
skills) and builds the Hermes developer's `claude-plugin/` with it. A new
`assemble_marketplace` calls `assemble_plugin` for `marketplace/backroom/` and
then adds `commands/pm.md`, `hooks/`, `bin/backroom-project`, `backroom.conf`,
the two bundled superpowers skills (`brainstorming`, `writing-plans`) and the
`+<sha>` version. The developer's plugin gets none of these.

## Context

Plan task 4 says to "replace `assemble_plugin <dest>` so it builds
`$c/marketplace`". `assemble_plugin` is also what builds the headless
developer's plugin for `run-claude.sh`, which the spec says stays unchanged
(story 4 scenario 4: a headless push is still denied as today).

## Options considered

- Build the full plugin for both. Simpler, but a headless run would load the
  `/backroom:pm` command and the push guard, whose `ask` answer has no one to
  approve it, and `backroom.conf` would be written into a profile folder.
- Two functions, as chosen.

## Reasoning

The headless runner needs no command or hook, and the spec says to leave it
alone. Keeping the base function and building on it costs a few lines and
changes nothing for the developer.

## Impact

The developer's plugin is byte-for-byte what it was (a test checks it has no
`hooks`, `commands` or `bin`). The session plugin is the full one.

## Next steps

None. The reviewer may ask for one function instead; it is a small change.
