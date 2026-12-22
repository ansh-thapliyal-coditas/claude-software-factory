---
name: factory-test
description: Software Factory testing workflow. Finds coverage gaps in an area or in the whole project, writes the missing tests following the project's test conventions, runs the suites through the gate runner and reports coverage and failures. Modifies test files only.
argument-hint: "[area: path, package or component; default: whole project]"
disable-model-invocation: true
---

# /factory-test

Area: `$ARGUMENTS`, or the whole project if empty.

## Step 0 (always first, before any other tool call)
1. Read `.factory/config.yaml` at the project root: the git top level, otherwise the current directory.
   - **It does not exist:** reply exactly
     `No .factory/config.yaml found in <root>. Run /factory-onboard first to detect the stack and create it.`
     and stop. Make no other tool calls and create no files.
   - **It cannot be parsed:** quote the problem and stop.
2. Invoke the `workflow-protocol` skill (Skill tool). Apply all sections. **Only test sources may change.**

## Stages

1. **Setup.** P1 (profiles), P2 (command `test`), P3.

2. **Baseline.** Run the test and coverage gates of the affected profiles (P6). Their names come from the profile routing. Record the baseline from `gates.json`.

3. **Gap analysis** (agent `test-engineer`, read-only for this step, with the `testing-strategy` and profile test skills). It returns ranked gaps:
   - untested public behaviour
   - error paths
   - edge cases
   - security rules: authz, validation
   - missing regression tests for recent fixes (`git log --oneline -20 -- <area>`)

   Coverage numbers guide the work, but **behaviour comes first**.

4. **Write tests** (agent `test-engineer`, `ALLOWED CHANGES` = test sources plus test resources). Cover the top gaps, at most about 15 tests per run unless the user asks for more. Then do the P5 diff check. Any non-test file changed must be reported and must not be kept without approval.

5. **Run.** Re-run the same gates (P6) into the same run folder (`gates.json` is overwritten).
   - A **new test that fails** shows either a real bug or a wrong test. Never weaken an assertion to make it pass. Report a real bug as a finding, with the failing test as evidence, and recommend `/factory-bugfix`.

6. **Report** (P8). Include the gaps found and covered, the baseline and final gate status, and the remaining gaps.
