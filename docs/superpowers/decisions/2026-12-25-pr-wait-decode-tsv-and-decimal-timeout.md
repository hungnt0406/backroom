# pr-wait decodes @tsv fields and reads timeouts as decimal

- **Decision** — `backroom-kit-pr-wait` decodes the `@tsv` escapes (`\t`, `\n`, `\r`, `\\`) of check names, links and workflows before it writes JSON. The previous head's passing check names are also read as `@tsv`, so the flake test (`earlier_pass`) compares two encoded names. `--timeout` has its leading zeros stripped and is capped at 9 digits (999999999 seconds).
- **Context** — A reviewer found that a check name with a tab, newline or backslash came back with a literal `\t` and never matched its earlier pass (FR-010), and that `--timeout 09` was read as octal by bash arithmetic and printed an error instead of a verdict.
- **Options considered** — Decode in bash and compare the encoded forms; switch the filters to `@json` and parse JSON strings in bash; use a rare separator byte instead of `@tsv`. For the timeout, `$((10#$n))` or stripping the zeros by hand.
- **Reasoning** — The filters stay as the plan gives them. A small decoder is simpler than parsing JSON in bash. Comparing the encoded forms is exact and line-safe, because `@tsv` leaves no raw newline in a name. `10#` still overflows on a long digit string, so the zeros are stripped and the length is capped.
- **Impact** — One more helper (`tsv_dec`) in the script. An unknown escape such as `\x` is kept as typed. The cap only changes timeouts longer than about 31 years. No interface change.
- **Next steps** — None. `BACKROOM_PR_WAIT_INTERVAL` is still read as is; a value with a leading zero is not covered by this fix.
