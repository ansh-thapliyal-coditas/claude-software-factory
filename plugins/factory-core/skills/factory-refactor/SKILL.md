---
name: factory-refactor
description: Software Factory refactoring workflow. Explains the problem in a code area, proposes improvements with their behavioural risks and the regression tests that will pin current behaviour, and waits for approval. Only then does it change the code, keeping API contracts unless authorised, and it proves behaviour is unchanged.
argument-hint: "<area: path, package, component or concern>"
disable-model-invocation: true
---

# /factory-refactor

Area: `$ARGUMENTS`. If it is empty, ask for the area and stop.

## Step 0 (always first, before any other tool call)
1. Read `.factory/config.yaml` at the project root: the git top level, otherwise the current directory.
   - **It does not exist:** reply exactly
     `No .factory/config.yaml found in <root>. Run /factory-onboard first to detect the stack and create it.`
     and stop. Make no other tool calls and create no files.
   - **It cannot be parsed:** quote the problem and stop.
2. Invoke the `workflow-protocol` skill (Skill tool). Apply all sections.

## Stages

1. **Setup.** P1 (profiles), P2 (command `refactor`), P3.

2. **Analysis** (agent `architect`, read-only, with the `technical-design` and `code-review` skills plus the profile skills). It returns:
   - the concrete problems, each with `file:line` (duplication, coupling, complexity, layering breaches, dead code)
   - the proposed improvements in small, independently shippable steps
   - the public contracts touched: endpoints, DTOs, exported types, DB schema
   - the behavioural risks

3. **Regression safety.** Ask `test-engineer` for a read-only list of the existing tests that cover the area, and of the gaps.

4. **Proposal.** Write `<RUN_DIR>/plan.md` containing:
   - the problems
   - the steps
   - the contracts preserved, and any change that would need authorisation
   - the characterisation tests to add **before** refactoring
   - the risks
   - out of scope

5. **Checkpoint (P7).** Present the proposal and stop. The user may approve only some of the steps.

6. **Pin behaviour.** `test-engineer` adds characterisation tests for the gaps. Run them: they must **pass on the unchanged code**.

7. **Refactor.** Delegate to the profile engineer agents, one step at a time. After each step, run the affected test gates. If a gate fails, fix it or revert that step's files (ask before reverting).

8. **Gates and review.** Run all gates. Then `code-reviewer` checks the diff against `plan.md` and gives particular attention to unintended behaviour or contract changes.

9. **Report** (P8). Include the before and after test evidence and the contracts confirmed unchanged. Propose a commit message (`refactor: …`).
