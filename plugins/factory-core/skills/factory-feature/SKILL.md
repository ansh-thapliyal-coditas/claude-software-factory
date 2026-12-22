---
name: factory-feature
description: Software Factory full feature workflow. Turns a requirement or ticket into a reviewed, tested change. The flow is acceptance criteria, impact analysis, plan, approval (Checkpoint A), implementation, tests, quality gates, independent code and security review, report, and final approval (Checkpoint B). Never commits by itself.
argument-hint: "<requirement text, path to a ticket file, next, or a backlog ID such as F-003>"
disable-model-invocation: true
---

# /factory-feature

Requirement: `$ARGUMENTS`. If it is empty, ask for the requirement and stop.

## Step 0 (always first, before any other tool call)
1. Read `.factory/config.yaml` at the project root: the git top level, otherwise the current directory.
   - **It does not exist:** reply exactly
     `No .factory/config.yaml found in <root>. Run /factory-onboard first to detect the stack and create it.`
     and stop. Make no other tool calls and create no files.
   - **It cannot be parsed:** quote the problem and stop.
2. Invoke the `workflow-protocol` skill (Skill tool). Apply all sections. Every brief carries its result format (P5).

## Backlog features
Applies when the argument is `next` or an ID such as `F-003`. For any other text, skip this section.
- Read `docs/backlog.md` and `docs/spec.md`. If either is missing, say that the backlog comes from `/factory-new`, and stop.
- **`next`** is the first `todo` feature whose dependencies are all `done` and that waits for no open question. If a feature is already `in-progress`, name it and ask whether to continue it first. If nothing qualifies, say what blocks the rest and stop.
- **An F-ID** that is `done`, has unfinished dependencies or waits for an open question: say so and stop.
- `requirement.md` = the feature's entry, the text of its requirements, and the matching parts of `docs/design.md`. Keep the backlog's AC numbers. The analyst may add edge cases, but a change to an agreed requirement is a question for the user.
- Name the feature in the plan and the report. Status changes in `docs/backlog.md` belong to this workflow:
  - after Checkpoint A is approved: `in-progress`
  - after Checkpoint B is approved: `done`, with `Tests:` listing the test classes or files that cover each AC. Only if every required gate passed and every AC has a passing test; otherwise leave it `in-progress` and say why.

## Stages

1. **Preconditions and setup.** P1 (profiles), P2 (command `feature`), P3. Save the requirement to `<RUN_DIR>/requirement.md`.

2. **Requirements** (agent `product-analyst`). Brief it per P5, with `INPUTS: requirement.md` and read-only access. Save its result to `<RUN_DIR>/requirements.md`. If it returns open questions that **block design**, ask them now and stop until they are answered. Non-blocking questions go into the plan as assumptions.

3. **Analysis and design** (agent `architect`). Inputs: `requirements.md`, the profiles and their paths, and the `SKILLS TO LOAD` from each relevant profile's routing (design stage). It returns the impacted components, the design, risks and an ordered step plan in which **every step names the files it may change**.

4. **Plan.** Write `<RUN_DIR>/plan.md` with these sections:
   - Requirement and acceptance criteria (with IDs AC1…)
   - Selected stages and skipped stages, with reasons (P4)
   - Design
   - Steps, with files per step and the profile/agent per step
   - Tests to add
   - Risks
   - Approvals needed: schema, API, dependencies, security (from `approvals:`)
   - Out of scope

5. **Checkpoint A (P7).** Present the plan summary, the risks and the approvals needed. Stop.

6. **Implement.** For each affected profile, delegate to the engineer agent named in its profile routing, with `ALLOWED CHANGES` set to that profile's files from the plan. Profiles whose file sets are disjoint may run in parallel. After each agent, do the P5 diff check. If an engineer reports a needed change outside the plan (a new dependency, a schema or API change), stop and ask.

7. **Tests** (agent `test-engineer`). Inputs: `plan.md`, the acceptance criteria and the changed files. Load the profile test skills from the profile routing. `ALLOWED CHANGES` = test sources only. The agent writes tests for every acceptance criterion and runs them.

8. **Quality gates.** Run all configured gates (P6).
   - On a failure, give the failing gate's log tail to the owning engineer agent, then re-run that gate.
   - Allow at most 3 fix rounds, then stop and report.

9. **Reviews.** Run these in parallel, read-only, with the inputs listed in P5 only:
   - `code-reviewer`, always
   - `security-reviewer`, unless the change is docs-only
   - `performance-reviewer`, only when P4 selects it
   - the profile migration review, when P4 selects it

   Fix every blocker and major finding through the owning engineer, then re-run the affected gates. Minor findings are listed and left unfixed unless they are trivial. Record each finding's status (fixed or open).

10. **Report.** Write `report.md` (P8). The summary leads with the gate result and any open findings.

11. **Checkpoint B (P7).** Present the summary, the remaining risks, open findings, pending approvals, and a proposed commit message in Conventional Commits form. **Do not commit.** If the user approves, make the commit only when they explicitly ask for it. For a backlog feature, approval also sets its status (see Backlog features).
