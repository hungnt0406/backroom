# Changelog

All notable changes to Backroom are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- The PM promotes `dev` to `main`, pushes, reinstalls and restarts the gateway when the owner replies `promote`. `install.sh` keeps the existing bot token when none is given.
- README and docs: setup, usage, architecture, troubleshooting, and an index of specs, plans and records.
- `tests/test_docs.sh`, which checks that the docs exist and their relative links resolve.

## [1.1] - 2026-11-15

### Changed

- `bin/version.sh` prints `backroom 1.1`.

## [1.0] - 2026-11-15

### Added

- The three-role team: PM, developer and reviewer Hermes profiles.
- `install.sh`, which installs or updates the profiles, and `tests/check_install.sh`.
- The board flow: tasks go from the PM through the developer and reviewer, and approved work is merged into `dev`.
- `bin/version.sh`, which prints `backroom 1.0`.
- The `bin/greet.sh` and `bin/shout.sh` trial scripts.

---

[← Back to README](README.md)
