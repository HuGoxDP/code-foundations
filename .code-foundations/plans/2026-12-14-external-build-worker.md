# Plan: External BUILD worker (opencode) for /code-foundations:build
**Created:** 2026-12-14
**Status:** complete
**Started:** 2026-12-14 23:26
**Current Phase:** done
**Completed:** 2026-12-14 23:47
**Duration:** 21 min
**Workspace:** worktree .claude/worktrees/external-build-worker + branch feature/external-build-worker (from fork/build-hygiene)
**Complexity:** simple
**Review cadence:** 2
**Check-ins:** checkpoints
---
## Context
**Problem:** `/code-foundations:build` always writes BUILD phases with a Claude subagent (68k–129k tokens per phase observed). Routine implementation could run on an external worker (opencode on OmniRoute tiers) while Claude spends tokens only on review, commits and decisions.

**Success criteria:**
1. A plan with `**Worker:**` builds a Standard phase through opencode, then reviews and commits it as today (shown by the smoke fixture).
2. A plan without `**Worker:**` follows the same path as now.
3. A worker failure falls back to the Claude build-agent, and the reason is logged.
4. The phase's execution-log entry records worker tokens and time.
5. `evals/wordcount.sh` passes and `node evals/validate-structure.mjs` exits 0 (it crashes on Windows today).

## Constraints
- Claude runs only through the official client; it never routes through OmniRoute or opencode.
- Without `**Worker:**`, build behaves exactly as now.
- The worker is opt-in: `**Worker:** opencode:<provider>/<model>` in the plan header; a phase may override it or set `none`.
- Full-gate and security-sensitive phases always build on Claude.
- REVIEW stays on post-gate-agent (sonnet); the orchestrator commits. Worker output lands like a wave member (cherry-pick into the build worktree).
- A worker failure (non-zero exit, timeout, empty diff, red suite) triggers one rebuild by `code-foundations:build-agent`; the reason goes to the execution log.
- No API keys or credentials in plan files, prompts or logs; opencode holds its own auth.

---
## Implementation Phases

### Phase 1: Eval scripts run on Windows
**Skills:** none -- one known-cause fix: `walk()` builds paths with `\` on Windows while lookups use `/`
**Model:** sonnet
**Gate:** Standard
**Depends on:** none
**File scope:** evals/**

**Goal:** `node evals/validate-structure.mjs` and the other `evals/*.mjs` scripts run on Windows and are green on HEAD.

**Scope:**
- IN: normalize path separators to `/` in the eval scripts' file walking and keys; fix, or deliberately re-baseline with a reason in `evals/BASELINE.md`, any real findings the crash was hiding.
- OUT: doctrine changes, new checks.

**Edge cases:** the crash may hide real violations on HEAD (including today's `fork/build-hygiene` commits and `.claude-plugin/marketplace.json`); POSIX behaviour must not change.

**Produces:** `node evals/validate-structure.mjs` exits 0 on Windows at the phase's commit; Phase 2 uses it as its structure gate.

**Done when:**
- [ ] DW-1.1: `node evals/validate-structure.mjs` exits 0 on Windows, and its file keys use `/` on every OS.
- [ ] DW-1.2: `inventory.mjs`, `section-wc.mjs` and `dup-spans.mjs` run on Windows without path errors; `bash evals/wordcount.sh` still exits 0.
- [ ] DW-1.3: a planted defect in a scratch copy (a broken link from a SKILL.md, or a missing anchor) is still reported with a non-zero exit, so the fix does not make the validator vacuous.

### Phase 2: External BUILD worker
**Skills:** aposd-designing-deep-modules, cc-defensive-programming
**Model:** sonnet
**Gate:** Standard
**Depends on:** Phase 1
**File scope:** references/**, commands/build.md, commands/plan.md, skills/planning/**, evals/build-smoke/**, evals/BASELINE.md, evals/*.tsv
**Security-sensitive:** yes -- the phase defines how an external model's diff enters the repo (untrusted input)

**Goal:** an optional `**Worker:**` field makes build run a phase's BUILD through `opencode run`, while REVIEW and the commit stay with Claude.

**Scope:**
- IN:
  - `**Worker:**` field in `references/plan-schema.md` and the planner templates; emitted only when the user asks.
  - New `references/external-worker.md`, the single home for the opencode details:
    - invocation: `opencode run -m <model> --agent build --worktree --format json --auto --archived`, run from the build worktree;
    - worker prompt: the BUILD template minus Claude-only steps (Skill loads, alsp, task tools);
    - finding the worktree: `git worktree list --porcelain` before and after the run;
    - integration: cherry-pick, like a wave member;
    - accounting: tokens and time from `step_finish` events.
  - `commands/build.md`: SETUP resolves each phase's worker and eligibility and shows it in the resolution table; the BUILD dispatch branches to the reference; fallback; execution-log fields.
  - A worker scripted event in `evals/build-smoke/` (README and expected.md).
  - Eval registries and baselines updated deliberately.
- OUT:
  - workers other than opencode;
  - the swarm-control MCP backend;
  - parallel worker waves beyond what the wave rules already allow;
  - auto-selecting a worker without the user asking.

**Edge cases:**
- **Worker output is untrusted.** Reject a diff that:
  - touches files outside the phase's `File scope`;
  - touches `.git/`, `.code-foundations/` or the plan file;
  - adds files matching secret patterns (`.env`, `*credentials*`, keys).
- **A worker phase without `File scope`** builds on Claude: there is no barricade to check the diff against.
- **The worker commits in its detached worktree:** integrate the diff against the recorded base sha, not just uncommitted changes.
- **Repo content may carry prompt injection** that steers the worker. Trust nothing the worker reports; only the File-scope check, the orchestrator's own suite run and REVIEW count.
- **Unknown or invalid model, opencode not installed, OmniRoute down:** fall back once, log the reason, never retry the worker in a loop.
- **Worktree removal can fail** while opencode's background service holds the directory (seen in the probe: "Permission denied"). Log it; it is not fatal.
- **`--worktree <name>` was ignored in the probe** (opencode picked a random name), so never rely on the name to locate the worktree.
- **Raw opencode JSON never goes into logs or the plan.** Extract only token counts, cost and duration.

**Produces:** the `**Worker:** opencode:<provider>/<model>[#variant]` field (header default, per-phase override or `none`), consumed by build SETUP; execution-log lines `Worker: <id>, tokens in/out, duration` and `Worker: <id> → fallback (<reason>)`, read by the trust report.

**Done when:**
- [ ] DW-2.1: `plan-schema.md` documents `**Worker:**`:
  - syntax `opencode:<provider>/<model>[#variant]`;
  - header default with a per-phase override, including `none`;
  - never assigned to Full or security-sensitive phases;
  - requires `File scope`;
  - carries no credentials.

  The planner emits it only when the user asks.
- [ ] DW-2.2: `references/external-worker.md` defines the full contract: invocation, prompt shaping, worktree discovery, integration against the base sha, token and time extraction, cleanup. It is linked from `commands/build.md`; the validator finds no orphan.
- [ ] DW-2.3: The diff barricade (File scope, protected paths, secret patterns) runs before integration. A rejection, non-zero exit, timeout, empty diff or red orchestrator suite run triggers exactly one fallback to `code-foundations:build-agent`. The fallback is recorded in the execution log as `Worker: <id> → fallback (<reason>)`.
- [ ] DW-2.4: For a worker phase, the execution-log entry records `Worker: <id>, tokens in/out, duration`.
- [ ] DW-2.5: With no `**Worker:**` in the plan, the BUILD path in `commands/build.md` is unchanged. The diff there only adds the worker branch and a SETUP column.
- [ ] DW-2.6: `references/external-worker.md` has a short "Backend choice" section with a design-it-twice comparison of at least two backends (`opencode run` CLI vs opencode's HTTP server API, as swarm-control uses), with the choice and its rationale.
- [ ] DW-2.7: `evals/build-smoke` gains scripted worker events, with matching `expected.md` lines:
  - a worker phase that succeeds;
  - one whose diff leaves `File scope` and falls back;
  - one that returns an empty diff and falls back.
- [ ] DW-2.8: The evals pass: `node evals/validate-structure.mjs` exits 0, `bash evals/wordcount.sh` exits 0, and `bash evals/dispatch-load.sh` does not regress. Any baseline growth is justified in `evals/BASELINE.md`.

---
## Test Coverage
**Level:** Per-phase

## Test Plan
- [x] Phase 1: the validator exits 0 on Windows at HEAD (DW-1.1); the other `.mjs` scripts and `wordcount.sh` run clean (DW-1.2).
- [x] Phase 1 dirty test: a planted broken link or anchor in a scratch copy makes the validator exit non-zero (DW-1.3).
- [x] Phase 2: the build-smoke read-through over the worker events matches `expected.md` (DW-2.1–2.5, 2.7).
- [x] Phase 2: the full evals run passes (DW-2.2, DW-2.8).
- [x] Phase 2 dirty test: in the smoke fixture, a worker diff touching a path outside `File scope` is rejected and falls back (DW-2.3).
- [x] Phase 2 dirty test: in the smoke fixture, a worker run that returns an empty diff falls back once, and the reason is logged (DW-2.3).
- [x] Phase 2: `git diff` of `commands/build.md` shows the existing BUILD dispatch lines unchanged, only additions for the worker branch and the SETUP column (DW-2.5).
- [x] Phase 2 dirty test: an invalid model id (`opencode:omniroute/does-not-exist`) leads to one fallback, not a retry loop (DW-2.3).

---
## Notes
- Probe 2026-12-14 (`opencode run -m omniroute/tier-c-fast --worktree --format json --auto` in a scratch repo):
  - Exit 0; the file was created in `~/.local/share/opencode/worktree/<hash>/<random-name>` on a detached HEAD.
  - Event types: `step_start`, `text`, `tool_use`, `step_finish`. `step_finish.part.tokens` and `.cost` carry the accounting.
  - The `--worktree cfprobe` name was ignored.
  - `git worktree remove` failed with "Permission denied" while opencode's service held the directory.
- The user's default opencode agent orchestrates subagents, so the invocation must pass `--agent build`.
- swarm-control (`E:/claude/swarm-control/src/opencode.js`) drives opencode through its background HTTP service with a password from `service.json`. It is a reference for DW-2.6, not a dependency.
---
## Decided During Build
_Filled by /code-foundations:build — one row per decision an agent made or question it raised:_
| # | Phase | Decision or question | Source | Status |
|---|---|---|---|---|
| 1 | 1 | The validator normalises CRLF to LF on every read (a second Windows cause after path separators); `evals/selftest-validate.sh` added as the DW-1.3 evidence script | experiment | assumed |
| 2 | 2 | The worker diff is soft-reset into one `wip(phase-N)` commit in its worktree, then `cherry-pick -n` into the build worktree (same path as wave integration; covers a worker that committed) | plan | assumed |
| 3 | 2 | The worker's self-reported status and Decisions are ignored and never logged; only the barricade, the orchestrator's suite run and REVIEW count | plan edge case | assumed |
| 4 | 2 | A startup, model or service failure marks the remaining worker phases `claude (worker unavailable)`, so the worker is never retried in a loop | default | assumed |
| 5 | 2 | The worker id must match `^opencode:[A-Za-z0-9._-]+/[A-Za-z0-9._:-]+(#variant)?$` before reaching a shell; the barricade also scans added lines for private-key and `AKIA` patterns | default | assumed |
| 6 | 2 | SETUP eligibility adds `command -v opencode`; the resolution table gains a `Worker` column showing the id or `claude (<reason>)` | default | assumed |
| 7 | 2 | `evals/wc-baseline.tsv` is not re-snapshotted (it is the lighten reference); word growth is justified in `evals/BASELINE.md` | default | assumed |
---
## Execution Log
_To be filled during /code-foundations:build_

### Phase 1: Eval scripts run on Windows (Gate: Standard)
- [x] BUILD: Discovery + design + implementation (stub → implement → validate) complete
- [x] REVIEW: DEFERRED — batch pending (tests green at commit)
- [x] Committed
Commit: 836e24d
Summary: `node evals/validate-structure.mjs` now exits 0 on Windows (posix path keys, CRLF normalised on read) and `evals/selftest-validate.sh` proves planted defects still fail it; it is the structure gate for later phases.
Covered by batch review 2026-12-14 (phases 1–1)

### Phase 2: External BUILD worker (Gate: Standard, security-sensitive)
- [x] BUILD: Discovery + design + implementation (stub → implement → validate) complete
- [x] REVIEW: Verification passed
- [x] Committed
Commit: ef47f88
Summary: A plan may name `**Worker:** opencode:<provider>/<model>[#variant]`; build then runs eligible Standard/Minimal phases through `opencode run`, checks the diff with a barricade, integrates it like a wave member and falls back once to the build-agent on any failure — all in `references/external-worker.md`, with the build-smoke fixture covering success and two fallbacks.
Fix: a328fa4 `fix(phase-2): verification fixes` — VERIFY's live run (opencode 2.5.1, `omniroute/tier-c-fast`, scratch repo, 3 runs: worker diff of 2 in-scope files, barricade, soft-reset + cherry-pick, suite green, tokens summed) found no `--variant` flag (variant goes inside `-m`) and that `--standalone` lets worktree removal succeed; re-review `2026-12-14-external-build-worker-phase-2-review-verify.md`: PASS.
Live dirty test (VERIFY): `-m omniroute/does-not-exist --standalone` → exit 1, a single `error` event, empty diff, worktree removed — the doctrine's non-zero-exit fallback path.
