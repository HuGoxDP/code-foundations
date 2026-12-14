# Review: Phase 1 - Eval scripts run on Windows

## Executed Results
- `node evals/validate-structure.mjs` -> "OK — 83 files, 20 skills, 0 problems", exit 0 (HEAD ef47f88, Windows)
- `bash evals/selftest-validate.sh` -> OK, 3 planted defects caught, exit 0
- `node evals/inventory.mjs HEAD` (1481 lines), `section-wc.mjs skills/planning/SKILL.md main WORKTREE`, `dup-spans.mjs`, `wordcount.sh`, `dispatch-load.sh` -> all exit 0
- Typecheck/lint: none exist for evals.

## Requirements
DW-1.1 PASS. validate-structure.mjs:18-23 imports posix and uses its relative/dirname/basename; walk uses posix.join (line ~33). Keys are '/'-separated and the run exits 0 on Windows. rd() normalises CRLF.
DW-1.2 PASS. The other scripts and wordcount.sh run clean (above).
DW-1.3 PASS. selftest-validate.sh plants an unlinked file, a missing anchor and a bad Skill() ref in a scratch copy, and each is reported with non-zero exit. My own plants in a mktemp copy: `Read(${CLAUDE_PLUGIN_ROOT}/references/nope.md)` added to SKILL.md gave [B] and exit 1. A bad Skill() ref in references/external-worker.md gave [C] and exit 1.
Edge case (crash hiding violations on HEAD, including fork/build-hygiene commits and marketplace.json): 0 problems on HEAD, so nothing was hidden. POSIX behaviour is unchanged: posix.* and the CRLF replace are no-ops for LF input.

**All requirements met:** YES

## Test-DW Coverage
- DW-1.3 is covered by selftest-validate.sh; DW-1.1 and DW-1.2 by the executed runs. Level is Per-phase; no gaps.

## Dead Code
None found.

## Correctness Dimensions
| Dimension | Status | Evidence |
|---|---|---|
| Concurrency | N/A | Single-process scripts |
| Error Handling | PASS | Missing optional files are guarded by existsSync |
| Resources | PASS | selftest cleans its mktemp dir via trap |
| Boundaries | PASS | CRLF normalised; a lone CR is not handled, which is out of scope |
| Security | N/A | No untrusted input |

## Cross-Phase Coherence
ef47f88 added references/external-worker.md and edited planning/SKILL.md and other docs. The validator walks them: it reported the planted bad Skill ref in external-worker.md, so the file is checked, not skipped. The suite passes on HEAD.

## Notes (non-blocking)
- selftest fresh() swallows cp errors (`|| true`), but a clean-copy pass check guards against a bad copy.
- A markdown link to a missing file in SKILL.md is not a validator check. Only Read(...) paths are checked, so the DW-1.3 "broken link" plant has to use that form. This is existing behaviour.
- sed in selftest check 2 is a no-op fallback; the anchors.tsv line alone triggers the failure.

**Verdict: PASS**
