# Docs checks and the changelog for --global

- **Decision** — `tests/test_docs.sh` no longer requires `docs/setup.md` to mention `--claude-scope`; it now requires `install.sh --global` in `docs/setup.md`, `INSTALL.md` and `README.md`, and `claude-global` in `docs/setup.md`. The existing Unreleased changelog line that added `--claude-scope` is left as it is, and a `### Removed` entry says it is gone. `INSTALL.md` gets table rows for the two new stop lines.
- **Context** — The `--claude-scope` section was replaced (Task 5), so the old docs check would keep a removed option documented. The plan names only an Unreleased entry for the changelog.
- **Options considered** — rewrite the earlier changelog line; delete it; leave it and add a Removed entry.
- **Reasoning** — The changelog records what happened on `dev`; leaving the earlier line and adding a Removed entry is the least surprising history. The new docs checks keep the feature documented.
- **Impact** — The Unreleased section mentions `--claude-scope` twice (added, then removed). The owner may fold them together at release.
- **Next steps** — The owner or PM may merge the two entries when cutting the release.
