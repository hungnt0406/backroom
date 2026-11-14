# The PM gets two superpowers skills by copy, not the whole plugin

- **Decision** — `install.sh` copies the `brainstorming` and `writing-plans`
  skill folders from the owner's superpowers fork into the `pm` profile. The
  fork is not installed as a Hermes plugin.
- **Context** — The fork ships a Hermes plugin (`.hermes-plugin/`). Reading it
  showed that it injects the full `using-superpowers` bootstrap into every
  session of the profile.
- **Options considered** — (1) Copy the two skills. (2) Install the fork as a
  plugin. (3) Point the profile's `skills.external_dirs` at the fork.
- **Reasoning** — The PM needs only those two skills, and its own instructions
  change several of their rules (a question limit, no plan approval, no
  execution hand-off). The plugin's bootstrap makes every superpowers rule
  mandatory, which would compete with those changes. A copy has no unknowns;
  option 3 depends on setting a list value through `hermes config set`, which
  was not verified.
- **Impact** — The copies do not follow the fork. Running `install.sh` again
  refreshes them.
- **Next steps** — None.
