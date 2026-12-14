# Review: Phase 2 - External BUILD worker (verify, a328fa4)

## Executed Results
- `node evals/validate-structure.mjs` -> OK, 83 files, 0 problems, exit 0
- `bash evals/selftest-validate.sh` -> OK, 3 planted defects reported
- `bash evals/wordcount.sh` -> exit 0
- `bash evals/dispatch-load.sh` -> TOTAL 7304. `git diff ef47f88 --stat` shows only references/external-worker.md changed, which is not dispatch-loaded, so no regression.
- `opencode run --help`: -m/--model (provider/model#variant), --standalone, --agent, --worktree [=name], --format, --auto, --archived are all listed.

## Requirements
DW-2.2: PASS. external-worker.md covers Run (invocation, prompt), worktree discovery (Run step 4), Integrate (base sha), Accounting, Cleanup. commands/build.md:112 and :196 link it. The validator reports no orphan.
DW-2.3: PASS. Barricade section runs before Integrate. Rejection, non-zero exit, timeout (124), empty diff and suite red all go to one Fallback. The log line `Worker: <id> → fallback (<reason>)` is specified. Evidence is desk-check plus the validator (doctrine markdown, no automated test possible).
DW-2.8: PASS. The three evals ran as above. The only change is non-loaded, so no baseline growth and nothing to justify in BASELINE.md.
FIX-1: PASS. The invocation uses only flags the help lists. The id minus `opencode:` is passed unchanged to `-m`, which documents `provider/model#variant`. The regex excludes `#` from the model part, so the variant is not smuggled through the model segment.

## Edge cases
- Unknown model, opencode missing, OmniRoute down: handled. A missing opencode resolves to claude at SETUP. Other failures surface as a non-zero exit or empty diff and trigger one fallback. The worker is never retried, and later worker phases are marked unavailable.
- Worktree removal failure: handled. Cleanup logs `worktree cleanup failed: <path>` and carries on, with no retry.
- Raw JSON: handled. Accounting extracts only tokens, cost and duration, and bars raw events from logs and the plan.
- Worker id validation: handled. The regex is applied before any shell use, and an invalid id is rejected, not quoted.

## Test-DW coverage
Per-phase. Execution evidence comes from the eval runs. DW items are doctrine assertions, covered by desk-check.

## Dead code
None.

## Correctness dimensions
- Concurrency: N/A, doctrine text.
- Error handling: PASS. Every failure path maps to the single fallback.
- Resources: PASS. Cleanup is unconditional.
- Boundaries: PASS (see Notes).
- Security: PASS. The id is validated and the diff barricade runs before integration.

## Loaded-skill criteria
- cc-defensive-programming: PASS. External input (worker id, worker diff) is validated at the barricade. There are no empty catches.
- aposd-designing-deep-modules: PASS. Backend A and B are compared and a choice is rationalized. The interface is one command.

## Notes
- `"$(cat prompt-file)"` puts the prompt on argv, which could hit an OS argument-length limit on very large prompts. opencode has `--file`. The failure would fall back anyway. Not demonstrated.

**Verdict: PASS**
