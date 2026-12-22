---
name: workflow-protocol
description: Software Factory workflow protocol. Covers run folders, git preflight, stage selection, delegation briefs and the agent result format, gate execution, approval checkpoints and engineering rules. Every /factory-* workflow loads it at the start. Use whenever you run or resume a factory workflow.
user-invocable: false
---

# Factory workflow protocol

The workflow skill has already done the config check (P1). Apply the sections the workflow names.

## P1. Profiles
For each name in `profiles:` of `.factory/config.yaml`, invoke the skill `<name>-profile` **once** and follow its routing for each stage. If a profile skill is missing, stop and say: *"Profile '<name>' is configured but plugin factory-<name> is not enabled."* Never use a profile that is not configured.

## P2. Run folder
`.factory/runs/<YYYYMMDD-HHMM>-<command>-<slug>/`, where:
- the timestamp comes from `date +%Y%m%d-%H%M`
- `<command>` is the workflow name without `factory-`
- `<slug>` is 2–5 kebab-case words from the task

Everything the run produces goes there: `plan.md`, `gates.json`, `gate-logs/`, `report.md`, and stage outputs (`<stage>.md`).

## P3. Git preflight (feature, bugfix, refactor, test)
1. Run `git status --porcelain`, ignoring `.factory/`. If anything else has changed, list it and ask whether to proceed on top of it or stop. Never stash, reset or overwrite those changes.
2. If the current branch equals `main_branch` and the change is more than a one-file fix, recommend `git switch -c factory/<slug>`. Run it only if the user agrees.
3. Record the base with `git rev-parse HEAD`. Reviews use the diff against this base.

## P4. Stage selection
Start from the workflow's stage list and adjust it with this table. Record the selected and skipped stages, with reasons, in `plan.md` (or `report.md`).
| Situation | Skip | Add |
|---|---|---|
| Docs-only (only `*.md`, `docs/**`, comments changed) | tests, security, performance; gates other than secret-scan | — |
| Small bug fix (≤ 3 files, no API, schema or security change) | architect design stage (keep a short RCA) | regression test |
| Schema or migration change (paths from profile routing) | — | migration review, rollback check; checkpoint if `approvals.schema_changes` |
| Authn, authz, crypto, secrets, input handling or security config touched | — | **mandatory** security review; checkpoint if `approvals.security_sensitive` |
| Query, cache, hot-path or concurrency code touched, or the user asked | — | performance review |
| Public API contract change | — | checkpoint if `approvals.public_api_changes` |
| New dependency | — | checkpoint with justification if `approvals.new_dependencies` |
| A profile not touched by the change | all stages of that profile | — |

## P5. Delegation brief (subagents start with an empty context)
```
TASK: <one paragraph>
RUN_DIR: <path>   PROJECT_ROOT: <path>   BASE: <sha or n/a>
PROFILES: <list>  MODULES: <list>        VERSIONS: <from config>   PROFILE PATHS: <profile → path>
INPUTS: <files to read: plan.md, requirements.md, issue.md; the diff command>
SKILLS TO LOAD: <from the profile routing for this stage>
ALLOWED CHANGES: <paths, or "none (read-only)">
RETURN: <copy the "Result format" block below verbatim>
```
- **Reviewers** (code, security, performance) get only the diff command (`git diff <BASE>` plus untracked files), `plan.md`, the acceptance criteria and the config. Never give them the implementer's reasoning.
- Parallel engineers are allowed only when their ALLOWED CHANGES sets are disjoint.
- **As soon as an agent returns, save its result verbatim** to `<RUN_DIR>/<stage>-<agent>.md` (for example `review-security-reviewer.md`) before doing anything else. Findings must survive a later failure.
- After any agent that may edit, run `git status --porcelain` and `git diff --stat`. If files outside ALLOWED CHANGES changed, say so and ask whether to keep or revert them.

### Result format (paste into every RETURN)
```
## Result
status: done | blocked | failed
summary: <≤ 5 lines; reviewers end with "verdict: approve | approve-with-comments | changes-requested | block">
## Findings
| id | severity (blocker|major|minor|info) | location (path:line) | issue | evidence (no secret values) | recommendation |
## Verified
- <claim> (`<command>` → exit <n>) or (<path:line> read)
## Not checked
- <area> (<why>)     # mandatory for reviewers
## Files changed      # agents that edit only
## Open questions     # optional
```
Severity: **blocker** = defect, vulnerability or data loss that must be fixed before merge; **major** = likely bug, missing test for a changed behaviour, or a race; **minor** = maintainability; **info** = observation.

## P6. Gates
- Run `factory-gates <RUN_DIR> [gate ...]` from the project root **in the foreground**, with a Bash timeout of 600000 ms (10 minutes).
- **Never end your turn while gates or agents are still running.** If a run is moved to the background, wait for its completion notice and then continue. Ending the turn early stops the workflow: in headless use the session ends, and interactively the user is left waiting.
- Exit codes: 0 passed, 1 a required gate failed, 2 incomplete, 3 config error.
- Read `<RUN_DIR>/gates.json`. **Report gate results only from gates.json.** Never infer a result.
- After a fix, re-run only the affected gates (by name).

## P7. Checkpoints
Present what the workflow names, and end with **"Reply `approve` to continue, or tell me what to change."** Then **end your turn**.
- Only explicit approval continues: approve, approved, yes / go ahead / proceed, LGTM.
- Any other reply is feedback: revise and ask again.
- Silence or an ambiguous reply is never approval.
- Never commit, push or open PRs. Propose a commit message and wait for an explicit request.

## P8. Report
Load the `reporting` skill, write `<RUN_DIR>/report.md` with its template, then run `factory-secret-scan <RUN_DIR>`. Redact anything it finds and re-run it until clean.

## P9. Engineering rules (every agent, every stage)
- Inspect before modifying. Follow the project's conventions and its detected versions.
- Make minimal changes. No unrelated refactors. Never upgrade frameworks or change the build tool or dependency strategy as a side effect.
- Never remove, skip or weaken tests to make a build pass. Never suppress security findings without evidence.
- Never claim tests passed or a bug is fixed without a command and its exit code.
- Destructive operations, schema changes, public API changes, significant new dependencies and security-sensitive changes need approval (P4 and `approvals:`).
