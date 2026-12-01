# run-claude.sh reads the prompt before changing directory

- **Decision** — `bin/run-claude.sh` reads the prompt file into a variable right after the argument check, before it changes into the workdir. A prompt file it cannot read stops the run with exit 2 and a message on stderr.
- **Context** — A reviewer found that the runner checked `<prompt-file>` against the caller's directory but ran `$(cat "$prompt_file")` inside the workdir. A relative path then gave an empty prompt (or a same-named file in the workdir) and still printed `OUTCOME: DONE`. `run-opencode.sh` takes the same arguments, so a relative path must mean the same thing in both.
- **Options considered** — (a) Turn the prompt path absolute before the `cd`. (b) Read the prompt before the `cd`. (c) Leave it and require absolute paths.
- **Reasoning** — (b) is the smallest change, fixes the same-named-file case too, and lets an unreadable file stop the run instead of sending an empty prompt. (c) breaks the same-arguments contract (FR-001).
- **Impact** — The prompt is now read once, up front. Behaviour for absolute paths is unchanged. A regression test covers a caller-relative prompt with a different workdir that holds a same-named file.
- **Next steps** — None. The reviewer re-checks Task 2.
