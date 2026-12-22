---
name: code-review
description: Factory code-review checklist and severity rules for reviewing a diff. Covers correctness, regressions, error handling, maintainability, test adequacy and fit with the existing architecture. Use when reviewing changes (code-reviewer agent, /factory-review, /factory-feature stage 9).
---

# Code review

## Process
1. Read the plan or ACs, then **every changed hunk with its surrounding code**. Unread code cannot be approved.
2. For every changed public signature, search for callers and check that they still compile and behave.
3. Map each AC or plan step to code and to a test. Missing either is a finding.
4. Apply the checklist. Report only issues with evidence, each with a concrete fix.

## Checklist
**Correctness**
- Logic matches the AC, including boundaries, null and empty handling, off-by-one, and inclusive vs exclusive ranges.
- Error paths: exceptions are not swallowed (an empty catch, or log-and-continue where failure matters), and errors map to the right response.
- Concurrency and transactions: read-modify-write races, transaction boundaries, and shared mutable state.
- Resource handling: streams and connections are closed, timeouts exist on remote calls.

**Regressions**
- Changed defaults, renamed fields or changed status codes break clients.
- Behaviour changes hidden in "refactor" diffs.
- Tests were modified to fit new behaviour, or weakened. This is a **blocker** unless the plan approved it.

**Maintainability**
- The change is minimal and in scope: no unrelated reformatting or refactors.
- It follows the project's layering and naming, with no duplication of existing helpers. Search before accepting a new util.
- No dead code, commented-out code, or debug output.

**Tests**
- New behaviour has tests at the lowest useful level. Bug fixes have a regression test.
- Tests assert outcomes, not just that no exception was thrown. They are deterministic.

## Severity guide
| Severity | Examples |
|---|---|
| blocker | wrong result on the main path, data loss, a removed or weakened test, a security hole, a broken build or contract |
| major | an unhandled error path, a missing test for a changed behaviour, a race, a performance regression on a hot path |
| minor | unclear naming, small duplication, a missing edge-case test of low risk |
| info | a suggestion with no defect |

## Anti-patterns in reviews
- Approving from the summary instead of the code.
- Restating linter output.
- Vague findings ("consider improving error handling") with no location or fix.
