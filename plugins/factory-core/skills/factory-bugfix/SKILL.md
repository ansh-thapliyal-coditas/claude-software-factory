---
name: factory-bugfix
description: Software Factory bug-fix workflow. Reproduces the bug with a failing test, finds the root cause, proposes the smallest safe fix, waits for approval, then fixes it and shows the same test passing, runs the gates, has the fix reviewed independently and writes a report.
argument-hint: "<bug description, issue text, or path to an issue file>"
disable-model-invocation: true
---

# /factory-bugfix

Issue: `$ARGUMENTS`. If it is empty, ask for the issue and stop.

## Step 0 (always first, before any other tool call)
1. Read `.factory/config.yaml` at the project root: the git top level, otherwise the current directory.
   - **It does not exist:** reply exactly
     `No .factory/config.yaml found in <root>. Run /factory-onboard first to detect the stack and create it.`
     and stop. Make no other tool calls and create no files.
   - **It cannot be parsed:** quote the problem and stop.
2. Invoke the `workflow-protocol` skill (Skill tool). Apply all sections. Load the `debugging-rca` skill.

## Stages

1. **Setup.** P1 (profiles), P2 (command `bugfix`), P3. Save the issue text to `<RUN_DIR>/issue.md`.

2. **Locate** (main session, read-only). Find the code path that the issue describes, and decide which profile owns it.

3. **Reproduce first** (agent `test-engineer`, with the profile test skills).
   - Brief: write the smallest test that **fails because of this bug** and passes once it is fixed. `ALLOWED CHANGES` = test sources only.
   - Run only that test with the profile's single-test command from the profile routing.
   - Record the command, exit code and failure message in `<RUN_DIR>/reproduction.md`.
   - The test must fail **for the reason in the issue**, not because of a compile error or a setup problem. If it fails for another reason, fix the test.
   - If reproduction is not feasible, write down why and what evidence the fix will rely on instead (logs, a code reading with `file:line`).

4. **Root cause.** Using the `debugging-rca` method, write the cause with `file:line` evidence and the smallest safe fix into `<RUN_DIR>/plan.md`. Include:
   - the alternatives you rejected
   - the blast radius: callers and other users of the changed code
   - any `approvals:` triggers

5. **Checkpoint (P7).** Present the reproduction evidence, the root cause and the proposed fix. Stop.

6. **Fix** (the profile engineer agent from the profile routing). `ALLOWED CHANGES` = the files named in the plan. Then do the P5 diff check.

7. **Prove it.**
   - Re-run the reproduction test with the same command. It must now pass; record the exit code.
   - Run all gates (P6).
   - Never change the reproduction test to make it pass.

8. **Review.** Delegate to `code-reviewer`, and also to `security-reviewer` if P4 applies. Give them the diff, `plan.md` and `issue.md` only. Fix blocker and major findings, then re-run gates.

9. **Report** (P8). Section 5 must show **before (failing) and after (passing)** for the regression test, each with its command and exit code. Propose a commit message (`fix: …`). Do not commit.
