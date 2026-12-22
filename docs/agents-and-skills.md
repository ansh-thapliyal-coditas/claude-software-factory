# Agents and skills

## Agents
Agents run as subagents with an empty context. Everything they need is in the **brief** (protocol P5): task, run folder, base commit, profiles, paths, versions, inputs, skills to load, allowed changes, and the result format. No agent can start another agent (`Agent` is not in any agent's tools).

| Agent | Plugin | Edits? | Use |
|---|---|---|---|
| `product-analyst` | core | no | requirement → testable ACs (`AC<n>: Given/When/Then`), edge cases, blocking vs non-blocking questions |
| `architect` | core | no | impact analysis citing existing patterns (`file:line`), the simplest design, ordered steps with exact files, risks, approval triggers |
| `test-engineer` | core | tests only | reproduction and AC tests in the project's existing style; runs them and reports the exit codes |
| `code-reviewer` | core | no (`disallowedTools`) | reads every changed file in full; checks ACs, regressions and conventions; verdict |
| `security-reviewer` | core | no | traces untrusted input to its sinks; checks authorization against sibling endpoints; secrets and config; never prints secret values |
| `performance-reviewer` | core | no | hot paths; every finding is either *measured* or *code:* evidence |
| `java-engineer` | java | yes, within ALLOWED CHANGES | implements from the plan, mirroring the nearest example; runs the single test, then the suite |
| `angular-engineer` | angular | yes, within ALLOWED CHANGES | the same for Angular (follows standalone/NgModule, signals/RxJS, zoneless, naming) |

Reviewers get only the diff, the plan, the ACs and the config, never the implementer's reasoning, so their review stays independent.

## Core skills
| Skill | Loaded by | Content |
|---|---|---|
| `onboarding-rules` | `/factory-onboard`, `/factory-new` | inventory, detection, config schema, settings template, what to write after approval |
| `workflow-protocol` | every workflow | P1–P9: profiles, run folder, git preflight, stage selection, delegation brief and result format, gates, checkpoints, report, engineering rules |
| `requirements-analysis` | product-analyst | AC writing and edge-case checklist |
| `technical-design` | architect | design-fit rules, step-plan format, approval triggers |
| `code-review` | code-reviewer | review checklist and severity rules |
| `debugging-rca` | bugfix | reproduce-first method, 5-whys, smallest safe fix |
| `testing-strategy` | test-engineer | test pyramid, gap ranking, determinism rules |
| `security-review` | security-reviewer | OWASP-oriented checklist, CWE mapping, secret handling |
| `performance-analysis` | performance-reviewer | evidence rules, common anti-patterns |
| `cicd-docker-review` | release, docker module | pipeline and Dockerfile checklist |
| `reporting` | every workflow | evidence rules (`[verified]` / `[assumed]`), report template, gate table |

## Java profile skills
| Skill | Module | Content |
|---|---|---|
| `java-profile` | — | descriptor: Detection, Gates, Modules, Routing, Scaffold |
| `java-spring-boot` | — | layering, DTOs, validation, ProblemDetail errors, transactions, Boot 3 vs 4 differences (plus `examples.md`) |
| `spring-security` | — | method and URL authorization, password storage, CORS/CSRF, actuator |
| `jpa-hibernate-postgres` | postgresql | entities, fetch plans, N+1, paging, indexes (plus `postgresql.md`) |
| `liquibase-migrations` | liquibase | changeset rules, rollback, no edits to applied changesets |
| `redis-caching` | redis | cache keys, TTL, eviction, serialisation |
| `java-testing` | — | JUnit 5, slice tests, Mockito, Testcontainers, single-test commands |
| `java-build-quality` | maven, gradle, docker | dependencies, scanners, quality tools; Maven, Gradle and Docker sections |

## Angular profile skills
| Skill | Content |
|---|---|
| `angular-profile` | descriptor: Detection, Gates, Routing, Scaffold (no modules yet) |
| `angular-architecture` | version-aware defaults, structure, signals vs RxJS, templates |
| `angular-forms-http` | typed reactive forms, HTTP services, interceptors, guards, tokens |
| `angular-testing` | runner-specific notes (Vitest, Karma, Jest), TestBed patterns, zoneless |
| `angular-quality` | lint and TS strictness, frontend security table, performance, accessibility |

Profile skills are only loaded when a workflow routes to them, and a profile plugin that is disabled for a project loads nothing.
