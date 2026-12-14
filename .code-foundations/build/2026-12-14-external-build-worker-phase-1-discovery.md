# Discovery + Design: Phase 1 - Eval scripts run on Windows

## Files Found
evals/validate-structure.mjs (crashed), inventory.mjs, section-wc.mjs, dup-spans.mjs, wordcount.sh (already fine: paths come from git, which emits `/`).

## Current State / Gaps
Two Windows causes, not one: (1) `walk()` used `path.join` -> `\` keys (TypeError); (2) core.autocrlf=true checks out CRLF, so after fix 1 the validator reported 1068 false problems (frontmatter `---\n`, headings, TSV phrases). No real doctrine findings: with LF-normalized reads it is 0 problems. No doctrine files touched, no re-baseline needed.

## Design
- Use `path.posix` for join/relative/dirname/basename (keys `/` on every OS); `rd()` wrapper normalizes CRLF to LF on every read. POSIX behaviour unchanged (posix ops == native there; no CR present).
- New evals/selftest-validate.sh: scratch copy, plants 3 defects, expects exit 1 (DW-1.3).

## DW Verification
| DW-ID | Status | Evidence |
|---|---|---|
| DW-1.1 | COVERED | `node evals/validate-structure.mjs` -> OK, exit 0 |
| DW-1.2 | COVERED | inventory/section-wc/dup-spans exit 0; wordcount.sh exit 0 |
| DW-1.3 | COVERED | `bash evals/selftest-validate.sh` |
All items COVERED: YES

## Recommendation
BUILD
