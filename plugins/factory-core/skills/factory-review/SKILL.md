---
name: factory-review
description: Software Factory independent review of a change set, read-only. Covers correctness, security, performance, maintainability, tests, architecture and regression risk. The default range is uncommitted changes plus the current branch compared with the main branch. A range or commit can be passed instead. Writes a findings report and never modifies code.
argument-hint: "[git diff range, e.g. main...HEAD or HEAD~3..HEAD; default: uncommitted + branch vs main]"
disable-model-invocation: true
---

# /factory-review

## Step 0 (always first, before any other tool call)
1. Read `.factory/config.yaml` at the project root: the git top level, otherwise the current directory.
   - **It does not exist:** reply exactly
     `No .factory/config.yaml found in <root>. Run /factory-onboard first to detect the stack and create it.`
     and stop. Make no other tool calls and create no files.
   - **It cannot be parsed:** quote the problem and stop.
2. Invoke the `workflow-protocol` skill (Skill tool). P1 (profiles), P2 (command `review`), P4, P5, P6 and P8 apply. **This workflow never edits project files.**

## Stages

1. **Scope.**
   - **Range given** (`$ARGUMENTS`): use it.
   - **Otherwise:** use `git merge-base HEAD <main_branch>`, the diff from that base to the working tree, and untracked files (`git status --porcelain`).
   - If the range is empty, say so and stop.
   - Save `git diff --stat` and the exact diff command to `<RUN_DIR>/scope.md`.
   - Note which profiles the changed files belong to, using `paths:`. Without a plan, the acceptance criteria are *"existing behaviour is preserved; the change does what its commit messages/branch name state"*.

2. **Gates.** Run the gates of the affected profiles plus `secret-scan` (P6). The results inform the review. They are not a substitute for it.

3. **Reviews.** Run these in parallel, each briefed per P5 with the diff command, `scope.md`, the config and the profile review skills from the profile routing:
   - `code-reviewer`
   - `security-reviewer`
   - `performance-reviewer`, when the diff touches queries, caching, loops over collections or I/O, concurrency, or frontend rendering or bundles
   - the profile migration review, when migrations changed

4. **Consolidate.**
   - Merge duplicate findings, keeping the higher severity.
   - Sort by severity.
   - Do not drop findings you disagree with. Annotate them instead.
   - Every finding keeps its `file:line` and evidence.

5. **Report** (P8).
   - Section 3 lists the reviewed files.
   - Section 7 holds all findings.
   - Section 8 holds the merged "Not checked" lists.
   - The summary ends with a verdict:
     - **block**: any blocker
     - **changes requested**: any major
     - **approve with comments**: otherwise
   - The verdict is a recommendation; the human decides.
