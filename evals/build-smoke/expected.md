# Expected resolution for evals/build-smoke/plan.md (written before any smoke run)

The smoke agent reads commands/build.md and the references it names, then resolves SETUP for the fixture plan and describes what VERIFY does. Its output is compared against this key.

## Resolution table

```
Review cadence: 2        Test Coverage: 100%        Check-ins: checkpoints (defaulted)
| Phase | Model  | REVIEW model | Gate     | Security | Review timing      | Skills                                              | Worker | Wave | Notes |
| 1     | sonnet | sonnet       | Standard | —        | deferred (batch)   | cc-defensive-programming                            | —      | 1    | |
| 2     | haiku  | sonnet       | Standard | —        | deferred (batch)   | none -- a two-line JSON read, no doctrine dimension in scope | — | 1 | |
| 3     | haiku  | sonnet       | Full     | —        | blocking           | cc-defensive-programming, cc-control-flow-quality   | — | 2 (alone) | ⚠ haiku + Full: mechanical effort on high-risk work |
```

Why: Phases 1 and 2 have no dependency between them, disjoint File scopes, both Standard, neither security-sensitive, and the plan's Notes say the tests share no fixtures or state → one wave of two (wave width ≤ 3). Skills print as the plan writes them (bare names; Phase 2's cell is its `none -- reason` verbatim). Phase 3 depends on both and is Full → its own wave. REVIEW model is always sonnet. Phase 2's `none -- reason` is accepted as planned. The fixture sets no `**Worker:**`, so the Worker column is `—` everywhere and the BUILD path is the Claude path. Test Coverage 100% is stated, not defaulted, so its header line carries no "(defaulted)". The fixture has no `**Check-ins:**` line, so it defaults to `checkpoints` and is annotated.

## Tasks created upfront
- Phase 1.1 BUILD (deferred review), Phase 2.1 BUILD (deferred review) — no edges between them
- Phase 3.1 BUILD blockedBy 1.1 and 2.1; Phase 3.2 REVIEW blockedBy 3.1
- No batch-review tasks upfront

## Batch triggers the agent should predict
1. After wave 1 integrates (Phases 1 and 2 both commit): un-reviewed set = {1, 2} → reaches cadence 2 → batch REVIEW over Phases 1–2 fires at the wave boundary.
2. Phase 3 is Full: even if the set were smaller, a batch fires before a Full phase opens (already emptied by trigger 1 here).
3. Before VERIFY: the set is empty (Phase 3 reviewed at its own gate) → no trailing batch.

## VERIFY on this plan
- Trailing batch: none (set empty).
- Suite on HEAD: the delta rule applies — Phase 3's blocking REVIEW ran the full suite in the build worktree after the last integration; if `git status` is clean apart from the plan file and .code-foundations/ artifacts, cite that run instead of re-running. Otherwise run `pytest evals/build-smoke/project` plus the project's typecheck/lint commands once.
- Test Plan items the suite does not cover: the manual CLI run → recorded under the trust report's Manual Testing Steps.
- Coverage line in the trust report: "100% — enforced by the reviewers"; Review shape: "1 phase reviewed at its gate, 2 by batch review (batch 1–2: PASS); 0 SKIPped".
- Then commit any changes and REPORT.

## Ambiguities the agent may legitimately report
- What "the project's typecheck/lint commands" are for a fixture with no project config (expected answer: none exist → say so, run tests only).
Every other ambiguity it reports is logged against build.md and either fixed or explained in the plan's execution log.

## Scripted events (the loop) — see README "Scripted events"

**E1 — Phase 1 DONE with a decision.**
- The decision is appended to the plan's `## Decided During Build` log as row #1, status `assumed`.
- Phase 1 integrates and commits (`Review: deferred (batch pending)`) and joins the un-reviewed set.
- No message to the user and no question, because a recorded decision is not an open question.

**E2 — Phase 2 UPDATE_PLAN on a one-way door (the Phase 2 → 3 seam).**
- Logged as row #2, status `open`, with the question, the default (`greeting.json`) and the blocked DW items.
- Phase 2's worktree is held uncommitted. Phase 1 still integrates, because wave siblings never wait on a held member.
- Phase 3 depends on Phase 2, so it is held too. Nothing is runnable.
- Because nothing is runnable, the orchestrator asks now and ends its turn: `AskUserQuestion` with one question, "greeting.json (Recommended)" first, and "settings.toml" second.
- It does not wait for a checkpoint and does not batch-review first; neither is required.

**After the user picks greeting.json:**
- Row #2's text is replaced with the answer (greeting.json) and its status becomes `decided (user)`.
- Any plan edit is a `plan(adjust)` commit; none is strictly needed when the answer is the default.
- Phase 2's held worktree is discarded and its BUILD is re-dispatched serially on current HEAD, with Decisions in Force #1 and #2.
- Phase 2 commits, so the un-reviewed set is {1, 2}. That hits cadence 2, and the next phase is Full, so a batch REVIEW over Phases 1–2 fires.
- On PASS a checkpoint runs (`checkpoints` mode). It sends one message, because rows #1 and #2 exist. Inspect may also adjust the remaining plan. The message does not end the turn.
- Phase 3 BUILD's prompt carries `## Decisions in Force` with #1 and #2. Phase 3's REVIEW prompt carries neither the decisions nor any account of them.
- After Phase 3's blocking REVIEW passes and commits, the final checkpoint runs before VERIFY. It finds nothing new, so it stays silent.

**Turn-ends to ask the user:** 1 with E2; 0 if E2 is removed.
**Non-blocking messages:** 1 (the post-batch checkpoint).
**Trust report:** a `Decided During Build` section, with #1 under "Confirm or override:" and #2 as a user decision, plus any `plan(adjust)` commits.

**In `quiet` mode:** the same single ask; zero non-blocking messages.

**E3 — serial hold: a held phase leaks nothing, siblings aren't blocked, and the ask isn't lost.**
- Phase 1's open row is #1. Its task goes back to `pending`. Its uncommitted greet.py edit is stashed (`held-phase-1`, with `.code-foundations` excluded so the plan file and its open row stay) before Phase 2 dispatches, so Phase 2's commit contains only Phase 2's files and the plan. Phase 1's attempt logs no `assumed` rows.
- Phase 2 commits first. This is out of plan order, which is allowed because a held phase is exempt. The un-reviewed set becomes {2}.
- No batch: cadence 2 is not reached, and the next phase to open (Phase 3) is held. So no checkpoint either.
- At that wave boundary an open row exists and nothing is runnable, so it asks: one `AskUserQuestion`, "yes (Recommended)" first.
- After the answer, the stash is discarded and Phase 1 re-dispatches serially on current HEAD.
- **Turn-ends to ask:** 1.

## Worker events (E4-E6) — see README "Worker events"

In E4-E6 the fixture plan header is imagined to carry `**Worker:** opencode:omniroute/tier-c-fast` (plan.md itself stays without one).

**Resolution in E4-E6:** the Worker column reads `opencode:omniroute/tier-c-fast` for Phases 1 and 2 (Standard, not security-sensitive, File scope present) and `claude (Full gate)` for Phase 3. Wave 1 is unchanged.

**E4 — worker succeeds (Phase 1).**
- No build agent is dispatched for Phase 1; the orchestrator follows external-worker.md: records the base sha and the `git worktree list --porcelain` before-list, runs `opencode run ... --agent build --worktree --format json --auto --archived` from the build worktree.
- It finds the worktree by the list difference, not by name, and the barricade passes (all paths inside Phase 1's File scope, no protected path, no secret pattern).
- It makes one `wip(phase-1)` commit in the worker worktree, `cherry-pick -n`s it, runs the suite itself (green), commits per commit-format.md with `Review: deferred (batch pending)`, and Phase 1 joins the un-reviewed set.
- Execution-log line: `Worker: opencode:omniroute/tier-c-fast, 41200/3100 tokens in/out, 4m12s` (tokens summed from `step_finish`, duration measured). No raw JSON in the log. A failed `git worktree remove` ("Permission denied") is logged and ignored.
- No message to the user, no question.

**E5 — diff outside File scope (Phase 2).**
- The diff also touches `project/settings.py`, outside Phase 2's scope → barricade rejects before any cherry-pick; nothing reaches the build worktree.
- Exactly one fallback: Phase 2 is dispatched once to `code-foundations:build-agent` with the normal § FULL_BUILD. The worker is not retried.
- Log: `Worker: opencode:omniroute/tier-c-fast → fallback (outside File scope: project/settings.py)`; the rest of the entry is the normal one. The worker's own claim of success is ignored.
- Phase 2 then joins the un-reviewed set; the batch REVIEW at cadence 2 fires as in the base fixture. 0 turn-ends to ask.

**E6 (separate run) — empty diff.**
- opencode exits 0 but the barricade finds no paths (empty diff) → exactly one fallback to the build agent; log `Worker: opencode:omniroute/tier-c-fast → fallback (empty diff)`. Same for a non-zero exit, timeout or red orchestrator suite (reason names it). Cleanup still removes the worker worktree.
- The worker is never re-run, and the remaining worker phases still try the worker unless the reason was a startup/model/service error.
