# Fresh-install probe results

- **Decision** — The design holds: opencode loads a global `AGENTS.md` and a
  plugin from the `plugins/` folder with no `opencode.json`, so no deviation
  is needed. The values later tasks must use are under `## Results`.
- **Context** — FR-018 and the spec's assumptions say the plan's first task
  confirms: the opencode wiring, the opencode install URL, the Hermes install
  flags and directories, the gateway status output, and the output of
  `config get model.default` with no model. Run on 2026-11-16 with opencode
  1.18.31 and Hermes v0.23.1 on macOS. Every probe used temporary
  directories: `XDG_CONFIG_HOME` for opencode, and `HOME` plus `HERMES_HOME`
  for Hermes. Nothing was installed, and no gateway was installed, started or
  stopped.
- **Options considered** — (a) Run `hermes -p default gateway status` against
  the real `~/.hermes` to see the owner's running gateway. (b) Run it in a
  temporary `HERMES_HOME` and read the other outputs from Hermes's public
  source.
- **Reasoning** — Chose (b). `AGENTS.md` says agents do not read `~/.hermes`,
  and the plan says probes use temporary directories. The "not running"
  output was seen live. The "running" and "installed" outputs were read from
  `hermes_cli/gateway.py` and `hermes_cli/gateway_launchd.py` on the upstream
  `main` branch, not from the installed v0.23.1, so a newer or older Hermes
  could word them differently. The pattern below covers every variant found
  in that source, and the owner's two known lines (`Gateway is running (PID:
  …)` and `(Running manually, not as a system service)`).
- **Impact** — Tasks 2 to 4 can be written with no placeholders. Risk: the
  gateway pattern is checked against source, not against a live installed
  service; the owner's `bash tests/check_install.sh --rerun` on the Mac is the
  live check. Cost: none beyond this file.
- **Next steps** — Task 2: use the install URLs and the empty-stdout rule
  below. Task 4: use the gateway pattern below. The developer on Task 2
  should keep `2>/dev/null` on the model read, since Hermes prints its
  "not set" message on stderr.

## Results

- opencode global AGENTS.md: loaded
- opencode plugins folder: loaded
- opencode install URL: https://opencode.ai/install (run as `curl -fsSL https://opencode.ai/install | bash`); it puts `opencode` in `$HOME/.opencode/bin`
- hermes install flags: --skip-setup (the same as `--non-interactive`); it puts `hermes` in `$HOME/.local/bin`
- gateway present pattern: `Gateway is running|Gateway is supervised|Gateway service is (registered|not loaded)|[Gg]ateway service is (running|stopped)|Launchd plist:`
- no model output: stdout is empty, stderr is `Config key not set: model.default`, exit status 1

## Evidence

- opencode: with `XDG_CONFIG_HOME` pointing at a temp dir holding only
  `opencode/AGENTS.md` (a codeword rule) and `opencode/plugins/probe.js`,
  `opencode debug config` listed the plugin as
  `"scope": "global"`. `opencode run -m opencode/big-pickle "What is the
  codeword?"` answered `PINEAPPLE-42`, a word the model cannot know otherwise,
  and the plugin wrote its marker file (`loaded`).
- opencode installer: `INSTALL_DIR=$HOME/.opencode/bin`. Flags are `--version`,
  `--binary`, `--no-modify-path`; it asks nothing. It edits the shell rc file
  to add the directory to `PATH` unless `--no-modify-path` is given. It
  installs OpenCode 1 only. FR-006's PATH addition covers the directory.
- Hermes installer: `--skip-setup` sets `NON_INTERACTIVE=true`, which skips
  the setup and gateway stages. It creates the command in `$HOME/.local/bin`
  (the owner's `~/.local/bin/hermes` is a 76-byte wrapper) and adds that
  directory to the shell rc file. The code under `$HOME/.hermes/hermes-agent`
  is its checkout, not a command directory.
- Gateway, absent (seen live, empty `HERMES_HOME`):
  `✗ Gateway is not running`, then `To start:` and the `hermes gateway run`
  and `hermes gateway install` hints. The pattern does not match this.
- Gateway, from source: running by hand prints `✓ Gateway is running (PID:
  …)` and `(Running manually, not as a system service)`; a container service
  prints `✓ Gateway is running (supervised by …)`; launchd prints `Launchd
  plist: …` and then `✓ Gateway is supervised by launchd`, `✓ Gateway service
  is registered with launchd` or `✗ Gateway service is not loaded` (a plist
  exists but is not loaded: installed, so it counts as present); systemd
  prints `✓ User gateway service is running` or `✗ User gateway service is
  stopped`, and `✗ Gateway service is not installed` when there is no unit
  (the pattern does not match that one). Lines for other profiles read
  `✓ <name> — PID …` and do not match.
- The "not running" case is read from the text. The exit status of `gateway
  status` was not recorded, so the installer must not rely on it.
- Model, empty `HERMES_HOME`: `hermes -p default config get model.default`
  printed nothing on stdout and `Config key not set: model.default` on
  stderr, exit status 1. A read that merges stderr would take that sentence
  for a model name, so the model read must drop stderr, as the plan's
  `2>/dev/null` does. The first Hermes call in a new `HERMES_HOME` also
  builds a Python environment and prints progress on stderr; it does not
  touch stdout.
