# Review: Phase 2 - external BUILD worker

## Executed Results
- validate-structure.mjs -> exit 0 (83 files, 0 problems); selftest-validate.sh -> OK (3 planted defects caught); wordcount.sh -> exit 0 (TOTAL 87581, -4.2% vs lighten baseline); dispatch-load.sh -> exit 0, 7304 words (loaded set unchanged: dispatch-templates/agents untouched in diff).
- Typecheck/lint: N/A (markdown doctrine). Build-smoke: read-through done.

## Requirements
- DW-2.1 PASS: plan-schema.md `## Worker` (syntax, header default/per-phase/none, never Full or security-sensitive, needs File scope, no credentials, only when user asks); plan.md and planning/SKILL.md templates say omit unless asked.
- DW-2.2 PASS: external-worker.md covers Run (invocation, prompt shaping, worktree discovery), Integrate (cherry-pick against recorded base), Accounting, Cleanup; linked at build.md:112,196; validator 0 orphans.
- DW-2.3 PASS: Barricade section runs before Integrate; reasons for empty/non-zero/timeout/suite red all route to Fallback (exactly one build-agent rebuild); log format matches verbatim.
- DW-2.4 PASS: Accounting section + commit-format.md line `Worker: <id>, <in>/<out> tokens in/out, <duration>`.
- DW-2.5 PASS: build.md diff only adds parse mention, Worker column, one Worker-phases paragraph; column is `—` with no worker.
- DW-2.6 PASS: "Backend choice" table A (CLI) vs B (HTTP API as swarm-control), Choice A with rationale and cost.
- DW-2.7 PASS: README E4-E6 and expected.md cover success, out-of-scope fallback, empty-diff fallback; traced against doctrine, outcomes match.
- DW-2.8 PASS: commands exit 0 as above; BASELINE.md section justifies growth.

## Edge cases
All handled: untrusted diff (barricade rules 2-5, protected paths, secret patterns by name and content); no File scope -> claude (no File scope); committed worker work (diff vs base sha, reset --soft + commit); injection (worker claims ignored, only barricade/suite/REVIEW); unknown model/no opencode/OmniRoute down (one fallback, never retried, later worker phases marked unavailable); cleanup failure logged non-fatal; worktree found by list diff not name; raw JSON never logged.

## Coverage (Per-phase)
Every DW item has execution evidence (validator/wordcount runs or smoke read-through).

## Dimensions / skills
Error handling, security: PASS (worker value regex-validated before shell use; barricade fails closed; symlink/submodule rejection). defensive-programming: external input validated at barricade, no empty failure paths. deep-modules: single reference with one entry point, design-it-twice present. No demonstrated defects.

## Notes (non-blocking)
- Secret check applies to added files only; edits to existing files adding secrets by content are covered only via added-line content patterns.
- wordcount counts doubled rows on Windows (documented).

**Verdict: PASS**
