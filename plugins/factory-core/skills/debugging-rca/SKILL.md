---
name: debugging-rca
description: Factory method for reproducing a bug, finding its root cause with evidence and choosing the smallest safe fix. Use for /factory-bugfix, or whenever a failing test, error report or unexpected behaviour must be explained before code is changed.
---

# Debugging and root-cause analysis

## Method
1. **Restate the bug** as expected vs actual, with the exact input or steps. If you cannot state it, ask.
2. **Reproduce at the lowest level that shows it.** Prefer a unit or slice test over an integration test, and that over a manual step. The test must fail *with the symptom from the report*. A compile error or setup failure is not a reproduction.
3. **Locate.** Follow the data from the entry point to the symptom. Read the code; do not guess from names. Use `git log -L` or `git blame` on the suspect lines to find when and why the behaviour changed.
4. **Explain the root cause** in one or two sentences with `file:line`: *"X does Y because Z, so input I produces O."* A root cause explains every observed symptom. If it does not, keep looking.
5. **Choose the fix:**
   - Fix the cause, not the symptom. Adding a null check where the null should never arise is a symptom fix.
   - Make the smallest change that fixes the cause without changing other behaviour.
   - List the blast radius: the other callers of the changed code and any data already affected.
   - Reject and note the alternatives: broader refactors are a separate task.
6. **Prove it.** The same reproduction test passes after the fix, and the full affected suite still passes.

## When reproduction is not feasible
Examples are an environment-only issue, a race, or third-party behaviour. Record:
- why it cannot be reproduced
- the evidence used instead: logs, `file:line` reasoning, a minimal repro outside the project
- how the fix will be validated after release

## Anti-patterns
- Changing code before the cause is known (shotgun debugging).
- Editing the test until it passes.
- Catching and ignoring the exception that exposed the bug.
- Fixing a sibling issue in the same change without approval.
