# Discovery + Design: Phase 2 - External BUILD worker

## Files Found
commands/build.md (SETUP table, Parallel Waves, Sub-Phase N.1), references/plan-schema.md, references/commit-format.md (execution-log entry), references/trust-report.md, references/dispatch-templates.md (FULL_BUILD), commands/plan.md + skills/planning/SKILL.md (phase template), evals/build-smoke/{README,expected,plan}.md, evals/BASELINE.md, evals/wc-baseline.tsv.

## Current State
No worker concept. Validator exits 0 (82 files). wordcount.sh already reports -4.6% vs the lighten-era baseline (stale by design), exit 0.

## Gaps
- Plan says "cherry-pick like a wave member": opencode makes its own detached worktree, so the orchestrator commits a wip commit there (reset --soft <base>) after the barricade, then `cherry-pick -n`.
- wc-baseline is the lighten baseline; not re-snapshotted (would erase the guard). Growth is justified in BASELINE.md instead.

## Code Standards
No docs/code-standards.md read needed for markdown doctrine; follow terse, table-first style of build.md.

## Test Infrastructure
validate-structure.mjs (orphans, paths, anchors), wordcount.sh, dispatch-load.sh, build-smoke scripted events (expected.md).

## DW Verification
| DW-ID | Status | Evidence |
|---|---|---|
| DW-2.1 | COVERED | plan-schema § Worker; validator + grep |
| DW-2.2 | COVERED | external-worker.md linked from build.md; validator orphan check |
| DW-2.3 | COVERED | external-worker.md § Barricade + § Fallback; smoke E5, E6 |
| DW-2.4 | COVERED | log line in external-worker.md, commit-format.md; smoke E4 |
| DW-2.5 | COVERED | build.md diff = worker branch + one SETUP column; fixture row shows `—` |
| DW-2.6 | COVERED | external-worker.md § Backend choice |
| DW-2.7 | COVERED | README E4-E6 + expected.md |
| DW-2.8 | COVERED | eval runs |
**All items COVERED:** YES

## Design Decisions
One deep module (references/external-worker.md) hides every opencode detail; build.md carries a 3-line branch. Interface to build: `resolve(phase) -> worker id | claude(reason)` and `run(phase) -> integrated diff | fallback(reason)`. Barricade = single validation point on the untrusted diff (cc-defensive-programming): model id regex-validated before reaching a shell, name-status check, symlink/submodule rejection, secret name+content scan, then the orchestrator's own suite. Worker self-report is ignored.

## Prerequisites
- [x] all in scope

## Recommendation
BUILD

## Verification fix
Live run showed: opencode has no `--variant` (use `-m provider/model#variant` as-is); default background service blocks `git worktree remove` (Permission denied), so the invocation now adds `--standalone`; cleanup failure documented as the rare case; cost may be 0 or absent. Edited only `references/external-worker.md` (Run step 3, Backend choice, Accounting, Cleanup). evals/build-smoke and plan-schema.md had no contradicting text.
