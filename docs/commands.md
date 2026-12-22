# Commands (workflow skills)

All workflows live in `factory-core/skills/factory-*`. They have `disable-model-invocation: true`, so they run only when you type them. Plugin skills are namespaced: `/factory-core:factory-review` always works, and `/factory-review` works when the name is unique.

## What every workflow does
1. **Step 0:** checks for `.factory/config.yaml`. If it is missing, the workflow replies *"No .factory/config.yaml found in <root>. Run /factory-onboard first…"* and stops, with no other action.
2. Loads `workflow-protocol` and the configured profiles (`<profile>-profile`).
3. Creates a run folder `.factory/runs/<YYYYMMDD-HHMM>-<command>-<slug>/`.
4. For workflows that change code: **git preflight**.
   - If there are uncommitted changes, it asks.
   - On the main branch, it recommends a branch and creates one only if you agree.
   - It records the base commit.
5. Selects stages (protocol P4: docs-only, small bug, schema change, security-sensitive, performance, API change, new dependency, untouched profile). Selected and skipped stages are recorded with reasons.
6. Delegates to agents with self-contained briefs. Saves each agent result to the run folder. Checks the diff after every agent that may edit.
7. Runs gates with `factory-gates`. Reports results **only** from `gates.json`.
8. Writes `report.md`, secret-scans the run folder, and stops at the final checkpoint with a proposed commit message.

**Checkpoint rule:** the workflow ends its turn with *"Reply `approve` to continue, or tell me what to change."* Only an explicit approval continues: approve, yes, go ahead, LGTM. Anything else is treated as feedback.

## /factory-onboard `[root]`
1. Builds a technology-neutral inventory.
2. Runs each profile's **Detection**. Unclear cases are asked about, never guessed.
3. Proposes `config.proposed.yaml` (validated by `factory-gates --check`), `settings.proposed.json` and a report.
4. **Checkpoint.**
5. Writes `.factory/config.yaml`, merges `.claude/settings.json` (Claude Code asks you to confirm this edit) and adds `.factory/runs/` to `.gitignore`.

No project code changes. Unknown languages are reported as *"no factory profile installed"*.

## /factory-feature `<requirement>`
1. Setup and preflight
2. `product-analyst`: ACs, edge cases and questions. Blocking questions are asked now.
3. `architect`: impact, design, risks, and a step plan with files per step
4. `plan.md`, then **Checkpoint A** (plan, approval triggers, assumptions)
5. Engineer agents per profile, with disjoint files
6. `test-engineer`: tests for every AC
7. Gates
8. `code-reviewer` and `security-reviewer`, plus `performance-reviewer` when relevant. They get the diff, plan and ACs only.
9. Fixes for blocker and major findings, then the affected gates re-run
10. Report and **Checkpoint B** (summary plus commit message; no commit)

## /factory-bugfix `<issue>`
1. Setup
2. Locate
3. `test-engineer` writes a test that **fails for the reported reason**. The command and exit code go in `reproduction.md`.
4. Root cause (`debugging-rca`)
5. Plan and **checkpoint**
6. Fix
7. The **same test passes**
8. Gates
9. Independent review
10. Report and final checkpoint

If the bug cannot be reproduced, the workflow stops and says so.

## /factory-review `[range]`
Read-only.
- **Scope:** the given range, or uncommitted changes plus the branch against `main_branch`.
- **Steps:** gates, then reviewers in parallel, then consolidated findings, then the report.
- **Verdict:** block, changes requested, or approve with comments. The human decides.

## /factory-test `[area]`
1. Baseline gates
2. Ranked gap list (read-only)
3. Tests written for the top gaps (**test sources only**, about 15 per run)
4. Gates and report

There is no approval checkpoint, because only test files may change; any other changed file is reported and not kept without approval. Tests are never deleted or weakened. A new test that exposes a real bug is reported as a finding.

## /factory-refactor `<area>`
1. Analysis
2. Regression-safety plan
3. **Checkpoint**
4. Pinning tests first (green on the old code)
5. Small steps, keeping the tests green
6. Gates and review

API contracts are kept unless you authorise a change.

## /factory-security, /factory-performance `[area]`
- **Security:** scanner gates plus `security-reviewer`.
- **Performance:** `performance-reviewer`. Each finding is marked *measured* or *inferred from code*.
- No code changes unless you ask after the report. A fix then follows the bugfix stages.

## /factory-release `[base]`
1. Runs every gate.
2. Reviews unreleased changes: security, configuration, migrations (with rollback), deployment artefacts, documentation.
3. Gives **GO**, **GO WITH RISKS** or **NO-GO** with evidence. Uncommitted changes count as not releasable.

Never tags, deploys or pushes.
