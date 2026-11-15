# Reviewer model is compared literally in check_install.sh

- **Decision** — `tests/check_install.sh` compares the reviewer's
  `model.default` to the PM's `BACKROOM_REVIEWER_MODEL` with `[ "$a" = "$b" ]`
  (whole value, literal, case-sensitive), not with `cfg_is`. `cfg_is` is
  unchanged for its other callers. A new `tests/test_check_install.sh` runs the
  script against a stub `hermes` in a sandbox.
- **Context** — `cfg_is` uses `grep -qiw`, a case-insensitive regex word match.
  It passed `gpt-6X1-sol-other` for `gpt-6.1-sol` and failed an identical
  `provider/model[fast]`. FR-020 says "equals".
- **Options considered** — (a) `grep -Fxq` in a new helper; (b) a string
  comparison inline; (c) make `cfg_is` literal (breaks its list-membership use
  for `terminal.env_passthrough`).
- **Reasoning** — A string comparison is the smallest change and is exact.
  The output is trimmed of whitespace the same way `install.sh` reads the
  default model.
- **Impact** — The live check no longer gives false passes or failures for the
  reviewer model. The new test needs no real Hermes.
- **Next steps** — None.
