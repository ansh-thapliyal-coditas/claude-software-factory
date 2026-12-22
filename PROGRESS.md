# PROGRESS

## Current state (2026-12-22): version 0.2.0, new-project support added and validated
`/factory-new`, backlog features (`/factory-feature next`), changed requirements and requirement status in `/factory-release`. Design: D9 in [docs/decisions.md](docs/decisions.md).

Results and gaps: [docs/validation-report.md](docs/validation-report.md). Evidence stays local in `tests/validation/evidence/`.

**Left for the user**
1. Run the 10-minute [manual checklist](tests/validation/manual-checklist.md) (interactive prompts).
2. Keep or remove the marketplace registration made during testing: `claude plugin marketplace remove software-factory`.

## Definition of Done
| # | Item | Status |
|---|---|---|
| 1 | Core works, documented, no Java/Angular logic | done. Only file-name patterns remain (`node_modules`, `target`, `.npmrc`) in the secret scanner |
| 2 | Profiles work independently and together | **partly**: onboarding and gates on all three samples; review on Java and Angular; feature flow on Java and on a full-stack project; bugfix flow on Java only |
| 3 | Onboarding activates only what applies | done (items 1–3) |
| 4 | All ten commands work | done, except that refactor ran only up to its approval checkpoint |
| 5 | Accurate gate runner | done (item 7) |
| 6 | Checkpoints, permission rules and hooks tested | done; interactive prompts **pending manual validation** |
| 7 | Reports separate verified from assumed | done (`reporting` skill) |
| 8 | Validation matrix complete | done; Docker checks skipped |
| 9 | Docs match the implementation | done; links checked |
| 10 | No future profiles, stubs or placeholders | done |
| 11 | New profile needs no core change | shown by [docs/extending.md](docs/extending.md); not tried with a real third profile |

## Anti-overengineering review
- **Agents:** 8, none merged. Reviewers need a separate context to stay independent.
- **Duplication:** only the config check (Step 0) is repeated, in 8 workflows. This is deliberate: it must run before anything else loads.
- **Unused parts:** none found. Every shared skill is referenced; there are no stubs. `CLAUDE.md` is 15 lines.

## Environment (detected 2026-12-15)
| Item | Result | Impact / workaround |
| --- | --- | --- |
| OS / shell | Windows 11 Pro 10.0.26200; Git Bash 5.2.37 (MSYS); PowerShell 5.1 | Scripts in bash (Git Bash); Windows behaviour documented |
| Claude Code | 2.1.280 | `claude plugin …` CLI and `claude -p` available |
| git | 2.53.0.windows.1 | Repo initialised (`main`) at Phase 2 start |
| JDK | Temurin 21.0.10 (`JAVA_HOME` set) | OK |
| Maven | not installed | Maven Wrapper 3.10.2 in `samples/java-api` (D7) |
| Gradle | not installed | Gradle Wrapper 9.9.4 in `samples/fullstack/backend` (D7). The daemon needs `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=<simple dir>` because of the 8.3 temp path |
| Node.js / npm | 24.13.1 / 11.8.0 | OK |
| Angular CLI | 21.1.4 (global) | OK |
| Docker | not installed; WSL not installed | Testcontainers ITs skip themselves; Docker gates → `skipped` (R2) |
| jq / yq | missing | Not needed: bash+awk design (D4) |
| Python | 3.14.3 | Not used by the factory (D4) |

## Deviations from the master prompt
1. The docs say subagents **can** nest (up to 3 levels). The constraint is kept on purpose by leaving `Agent` out of agent tools (D3).
2. **Workflows are skills**, not `commands/` files (D2).
3. **Plugins cannot ship permission rules.** Onboarding proposes a settings snippet (D1).
4. A `<profile>-profile` descriptor skill per profile (D5).
5. **Coverage thresholds** are not in `config.yaml` (D6).
6. **Shared gates:** only `secret-scan` is scripted.
7. `architect` does not write the run folder.
8. The protocol, templates and schema live in skill bodies, not in reference files (D8).
9. **Defect fixtures** are a script (`samples/defect-fixtures/apply.sh`), not patch files. It does not depend on line endings and refuses to touch the real samples.

## Known limitations
See "Not validated" in the validation report and "Limits" in [docs/safety.md](docs/safety.md).
- `samples/java-api` keeps one real bug on purpose, for scenario 05: title search matches only the start of the title, while its README says "contains".
