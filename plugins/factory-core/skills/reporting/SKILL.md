---
name: reporting
description: Factory report template and verified-vs-assumed evidence rules for run reports (report.md), gate tables built from gates.json and finding tables. Use whenever writing or checking a Software Factory report or summarising gate results.
---

# Reporting

## Evidence rules
1. **Gate and test results come only from `gates.json`,** or from a command run in this session and quoted with its exit code. No `gates.json` means the gates did not run: say so.
2. **Tag every behavioural claim:**
   - `[verified]`, plus evidence: `` `<command>` → exit <n> ``, `gates.json: <gate> = <status>`, or `<path:line> inspected`
   - `[assumed]`, for an inference or recommendation that was not checked
3. **No secrets or personal data.** Write `[REDACTED]` instead. Before finishing, run `factory-secret-scan <RUN_DIR>`; fix what it finds and run it again until it is clean.
4. **Summary ≤ 10 lines.** Lead with the result and what needs the user's attention.
5. **Be honest.** List failed, skipped and not-configured gates and unfixed findings. Never omit them.

## Gate table from gates.json
Show `result` and `summary` first. Then one row per entry in `gates[]`: `name | required | status | exit_code | duration_s | reason`. For failed gates only, quote `output_tail`, at most 15 lines.

## Template: `<RUN_DIR>/report.md`
Sections that do not apply contain `n/a (<reason>)`; never delete them.
```markdown
# <Command>: <task title>

## 1. Summary
<≤ 10 lines: what was done, result (from gates.json), what needs attention>

## 2. Context
- Project: <project>   Run: <run folder>   Base: <git sha>
- Task: <one line>
- Profiles: <list>   Modules: <list>
- Stages run: <list>; skipped: <stage (reason)>

## 3. Files
- Inspected: <paths or globs>
- Modified: <path (purpose)> | none

## 4. Implementation and decisions
- <decision> (<reason>) [verified|assumed]

## 5. Tests
| Gate / command | Status | Evidence |
|---|---|---|

## 6. Quality gates (from gates.json)
Overall: <passed|failed|incomplete>  (passed n, failed n, skipped n, not_configured n, manual_review n)
| Gate | Required | Status | Exit | Duration (s) | Reason |
|---|---|---|---|---|---|

## 7. Review findings
### Security
| Severity | Location | Issue | Recommendation | Status |
|---|---|---|---|---|
### Performance
### Code review

## 8. Limitations, approvals, next steps
- Known limitations:
- Pending approvals:
- Not checked: <merged from agents>
- Recommended next steps:
```
