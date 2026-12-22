# Validation report

Runs on 2026-12-15 and 2026-12-22. Windows 11, Git Bash, Claude Code 2.1.280, JDK 21, Node 24, **no Docker**.
Workflows ran as real headless sessions (`claude -p`) on throwaway copies of `samples/`. The checks look at files, git state and `gates.json`. Raw evidence stays in `tests/validation/evidence/` (not committed: it contains machine paths); re-running a scenario recreates it.

## Matrix
| # | Item | Scenario | Result |
|---|---|---|---|
| 1 | Java-only onboarding activates no Angular | `01-onboard-java.sh` | **passed** 14/14 |
| 2 | Angular-only onboarding activates no Java | `02-onboard-angular.sh` | **passed** 14/14 |
| 3 | Full-stack onboarding: both profiles, right modules | `03-onboard-fullstack.sh` | **passed** 12/12 and 6/6 |
| 4 | Feature flow stops at both checkpoints | `04-feature-java.sh` | **passed** 19/19 (21 min) |
| 5 | Bugfix: failing, then passing regression test | `05-bugfix-java.sh` | **passed** 15/15. The new test exits 1 on the old code and 0 after the fix |
| 6 | Review detects the deliberate defects | `06-review-defects.sh` | **passed**: Java 4/4, Angular 1/1 |
| 7 | `gates.json` statuses are accurate | `07-gates-real.sh` | **passed**: java-api 14/14, angular-app 14/14, fullstack 21/21 |
| 8 | Hooks and permission rules | `08-guardrails.sh`, `tests/core` | **passed** 8/8 in a session; 95/95 unit tests. Prompts: **pending manual validation** |
| 9 | Clear stop without a config | `09-missing-config.sh` | **passed** 15/15 (review, test, feature) |
| 10 | No secrets in reports | `factory-secret-scan` on every saved run folder | **passed**: 11 folders, 0 findings |

**The other commands** (`10-other-commands.sh`): security 7/7, performance 6/6, release 8/8, test 8/8 (13 tests added, none removed). Refactor 6/6, **up to its approval checkpoint only**; the change itself was not run.

**Statuses seen on real projects (item 7):** `passed`; `failed` (Java tests with the defects applied); `skipped` (Docker not installed, no coverage provider); `not_configured` (no dependency scanner). `manual_review` is covered by unit tests only.

## Item 6 in detail
| ID | Defect | Found |
|---|---|---|
| D1 | missing authorisation on DELETE | yes |
| D2 | request body not validated | yes |
| D3 | swallowed exception | yes |
| D4 | N+1 query | yes |
| D5 | XSS through `bypassSecurityTrustHtml` | yes |

One counted run per sample. Five obvious defects in small diffs are a smoke test: do not read this as a 100 % detection rate on real code. A match means a finding names the file and a keyword for the defect. An earlier Java run ended before its report (0/4) because of the background-gates bug below.

## Bugs that validation found (all fixed)
1. Workflows stopped because plugin files outside the project need read permission. Content moved into skill bodies (D8).
2. Long gates ran in the background and the workflow ended without a report.
3. The report secret scan skipped git-ignored run folders, so it checked nothing.
4. The guard blocked valid writes when Windows used a short path.
5. The scanner flagged shell defaults such as `${DB_PASSWORD:-x}`.

## Not validated
- **Skipped, no Docker:** Testcontainers integration tests, image builds, and anything against a real PostgreSQL or Redis.
- **Pending manual validation:** interactive prompts and unclear replies at a checkpoint. See [manual-checklist.md](../tests/validation/manual-checklist.md).
- **Not run:** the feature and bugfix flows on the Angular and full-stack samples; the refactor stages after approval; macOS and Linux (scripts pass under `gawk --posix` only); a workflow from an installed copy (sessions used `--plugin-dir`; installing all three plugins from GitHub and disabling one per project were each tested once).
