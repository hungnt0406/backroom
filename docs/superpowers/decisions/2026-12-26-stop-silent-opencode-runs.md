# Stop opencode runs that go silent

- **Decision:** `backroom-kit-review` stops opencode after 10 minutes with no new output or 30 minutes in all. `run-opencode.sh` stops it after 30 minutes with no new output and has no total limit. Time is counted in one-second loops. `/backroom:review` runs a stopped reviewer once more on `opus`; the plan review does not.
- **Context:** On 2026-12-26 a spec review hit a usage limit, resumed, then went silent. Nothing ended it or told the session.
- **Options considered:** Look for the usage-limit error in opencode's log; one total time limit; watch for silence. For the code, one shared helper or the same few lines in both scripts.
- **Reasoning:** The run also went silent after the limit cleared, so looking for the error is not enough. Builds have longer quiet steps and the board already caps them at 1 or 2 hours. Counting loops keeps a laptop's sleep from looking like silence. The scripts are installed in different places, so a shared helper would need installer changes.
- **Impact:** A stuck run ends with a reason and leaves no process behind. A single step that is quiet for longer than the limit, or a long wait for a usage limit, is stopped too; the limits can be raised with environment variables. The stop code exists twice. A stopped plan review still leaves the plan unreviewed, as any failed one does.
- **Next steps:** The owner reviews and merges, then runs `install.sh` after the promotion to `main`. If two reviews on one model keep hitting the limit, move one to another model.
