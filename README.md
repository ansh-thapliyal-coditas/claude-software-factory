# Software Factory for Claude Code

A set of Claude Code plugins that turn a requirement, bug or review request into a **planned, tested, reviewed and reported** change, with **explicit human approval** at the checkpoints that matter. It runs on a normal Claude Code subscription: no API key, no external AI services, no MCP servers, no daemons.

| Plugin | What it adds |
|---|---|
| `factory-core` | `/factory-*` workflows; 6 shared agents (analyst, architect, test engineer, code/security/performance reviewers); 10 shared skills; gate runner; secret scanner; safety hooks. **Technology-neutral.** |
| `factory-java` | Java 21 / Spring Boot profile: `java-engineer` agent and skills for Spring, Security, JPA/PostgreSQL, Liquibase, Redis, testing, Maven/Gradle/Docker |
| `factory-angular` | Angular profile: `angular-engineer` agent and skills for architecture, forms/HTTP, testing, quality/security/a11y |

## Requirements
- Claude Code (tested with 2.1.280) and git
- bash and POSIX awk. On Windows, the Git Bash that Claude Code already uses is enough. No jq, yq or Python needed.
- Your project's own toolchain: JDK plus the build wrapper, and Node/npm

## Install (once per machine)
```bash
claude plugin marketplace add ansh-thapliyal-coditas/claude-software-factory
claude plugin install factory-core@software-factory
claude plugin install factory-java@software-factory      # if you work on Java projects
claude plugin install factory-angular@software-factory   # if you work on Angular projects
```
Each project enables only the profiles it needs (see onboarding), so installing both is safe.

To work on the factory itself, clone the repository and add the local folder instead: `claude plugin marketplace add "<path to your clone>"`.

## Start a new project
In an empty folder that contains the client's requirements document (Markdown, text or PDF):
1. Run **`/factory-new requirements.md`**. It lists gaps, contradictions and questions, then writes a specification, a design and a feature backlog in `docs/`.
2. After you approve them, it creates a small running application with tests and proposes the factory config.
3. Commit, start a new session, and build one feature at a time with **`/factory-feature next`**.

If the client changes the requirements, run `/factory-new` again with the new document: it shows the impact before it edits anything.

## Use in an existing project
1. Open Claude Code in the project and run **`/factory-onboard`**.
   - It detects the stack and proposes `.factory/config.yaml`, a `.claude/settings.json` (enabled plugins plus permission rules), and a `.gitignore` entry.
   - It writes nothing until you reply `approve`.
   - Start a new session afterwards.
2. Use a workflow:

| Command | Does |
|---|---|
| `/factory-new <document>` | requirements document → spec, design, backlog → **approve** → running skeleton with tests → **approve** |
| `/factory-feature <requirement, next or F-ID>` | ACs → design → plan → **approve** → implement → tests → gates → independent review → report → **approve** |
| `/factory-bugfix <issue>` | failing reproduction test → root cause → **approve** → fix → same test passes → gates → review → report |
| `/factory-review [range]` | read-only review of your uncommitted or branch changes |
| `/factory-test [area]` | coverage gaps → new tests (test files only) → run → report |
| `/factory-refactor <area>` | problems → proposal plus regression tests → **approve** → change → behaviour unchanged |
| `/factory-security [area]` / `/factory-performance [area]` | evidence-based review; fixes only if you ask |
| `/factory-release [base]` | go / no-go from all gates and release checks; with a backlog, also which requirements are built and tested |

Each run leaves a folder in `.factory/runs/<timestamp>-<command>-<slug>/` containing `plan.md`, `gates.json`, gate logs, agent results and `report.md`. **The factory never commits, pushes or merges.** It proposes a commit message and stops.

## Documentation
| Doc | For |
|---|---|
| [docs/commands.md](docs/commands.md) | every workflow, its stages and checkpoints |
| [docs/agents-and-skills.md](docs/agents-and-skills.md) | what each agent and skill does |
| [docs/configuration.md](docs/configuration.md) | `.factory/config.yaml`, gates, formatters, approvals |
| [docs/safety.md](docs/safety.md) | permission rules, hooks, checkpoints, limits |
| [docs/extending.md](docs/extending.md) | adding a technology profile (worked Python/FastAPI example) |
| [docs/troubleshooting.md](docs/troubleshooting.md) | known issues, including Windows |
| [docs/architecture.md](docs/architecture.md), [docs/decisions.md](docs/decisions.md) | design and rationale |
| [docs/validation-report.md](docs/validation-report.md) | what was validated, how, and the results |

## Repository
`plugins/` holds the three plugins. `samples/` has three runnable sample projects and the defect fixtures. `tests/core/` holds the deterministic script tests and `tests/validation/` the headless Claude Code scenarios. Developer notes are in [CLAUDE.md](CLAUDE.md).

## License
[MIT](LICENSE)
