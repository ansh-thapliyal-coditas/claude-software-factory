# Software Factory: architecture

> Status: Phase 1 design **approved 2026-12-15**; updated in Phase 6 to match what was built.
> Platform facts are in [claude-code-conventions.md](claude-code-conventions.md). Rationale is in [decisions.md](decisions.md) (D1–D8).

## 1. Layers
| Layer | Contents | Knows about Java/Angular? |
| --- | --- | --- |
| **Generic core** (`factory-core` plugin) | 10 workflow skills, the `workflow-protocol` skill, 10 shared skills, 6 shared agents, gate runner, secret scanner, safety hooks | **No** |
| **Profiles** (`factory-java`, `factory-angular`) | an engineer agent, technology skills, and a **profile descriptor skill** | Only its own technology |
| **Modules** (maven, gradle, postgresql, liquibase, redis, docker) | sections or skills inside a profile, active only when listed in `modules:` | — |

### The profile contract
Each profile plugin ships one skill named `<profile>-profile`. Its body has five sections:

| Section | Purpose | Used by |
|---|---|---|
| **Detection** | marker files, path, versions, modules, formatter | `/factory-onboard` |
| **Gates** | gate lines per build tool and module, each with its precondition | `/factory-onboard` |
| **Modules** | module → skill or section to load | every workflow |
| **Routing** | engineer agent; skills per stage; test sources; single-test commands; permission rules; approval triggers | every workflow |
| **Scaffold** | how to choose versions, generate a new project, its minimal content and first tests | `/factory-new` |

Core workflows never name a technology. They say: *"for each profile in `profiles:`, invoke `<profile>-profile` and follow its routing for this stage"*. A new technology is a new plugin with the same sections (worked example: [extending.md](extending.md)).

Why skill bodies and not supporting files (D8): reading a plugin file outside the project directory is permission-checked, so headless runs deny it and interactive runs prompt. A skill body loads through the Skill tool without a file read.

## 2. Distribution and activation
- One **local marketplace** (`.claude-plugin/marketplace.json`, name `software-factory`) with three plugins. Developers install it once per machine (see [README](../README.md)).
- **Per project, `/factory-onboard`:**
  - detects profiles through every available `*-profile` skill
  - writes `.factory/config.yaml` only after approval
  - proposes `.claude/settings.json`: `extraKnownMarketplaces`, `enabledPlugins` (profiles that do not apply are set to **`false`**), and permission rules from the core plus each profile
- **R1 validated:** a project-level `false` removes a user-scope-installed plugin from the session.
- Claude Code asks before editing its own `.claude/settings.json`, even in accept-edits mode. When that is denied, onboarding leaves `settings.proposed.json` in the run folder for the user to copy.

## 3. Repository layout
```
Software Factory/
├── .claude-plugin/marketplace.json
├── plugins/
│   ├── factory-core/
│   │   ├── .claude-plugin/plugin.json
│   │   ├── bin/               # factory-gates, factory-secret-scan (on the Bash PATH)
│   │   ├── hooks/hooks.json   # PreToolUse guard, PostToolUse formatter
│   │   ├── scripts/           # run-gates.sh, secret-scan.sh, guard.sh, format.sh, lib/*.awk
│   │   ├── skills/            # 10 factory-* workflows, workflow-protocol, 10 shared skills
│   │   └── agents/            # 6 shared agents
│   ├── factory-java/          # agents/java-engineer.md, skills/java-profile + 7 skills
│   └── factory-angular/       # agents/angular-engineer.md, skills/angular-profile + 4 skills
├── samples/                   # java-api (Maven), angular-app, fullstack (Gradle + Angular), defect-fixtures
├── tests/
│   ├── core/run-tests.sh      # deterministic tests of the scripts (no Claude)
│   └── validation/            # headless scenarios (claude -p), fixtures, evidence, manual checklist
├── docs/
├── CLAUDE.md
├── PROGRESS.md
└── README.md
```

## 4. Agents (8)
Every agent leaves `Agent` out of `tools` (no nesting) and inherits the session model. Each returns the **result format** that the brief carries in its RETURN section (defined in `workflow-protocol`):
- `status`, `summary`
- a findings table: severity `blocker|major|minor|info`, `path:line`, issue, evidence, recommendation
- `Verified` (each with its command and exit code, or the file read)
- `Not checked`

| Agent | Plugin | Responsibility | tools |
| --- | --- | --- | --- |
| `product-analyst` | core | Requirement → acceptance criteria, edge cases, open questions | Read, Grep, Glob, Skill |
| `architect` | core | Impact, design, risks, step plan with files per step; returns it, and the main session writes `plan.md` | Read, Grep, Glob, Bash, Skill |
| `test-engineer` | core | Writes and runs tests with the profile test skills | Read, Grep, Glob, Edit, Write, Bash, Skill |
| `code-reviewer` | core | Independent review of the diff against the plan and ACs | Read, Grep, Glob, Bash, Skill; `disallowedTools: Edit, Write, NotebookEdit` |
| `security-reviewer` | core | OWASP, authn/authz, input validation, secrets, dependencies | same as code-reviewer |
| `performance-reviewer` | core | Queries, N+1, caching, concurrency, frontend performance; evidence required | same as code-reviewer |
| `java-engineer` | java | Backend implementation; preloads `java-spring-boot` | Read, Grep, Glob, Edit, Write, Bash, Skill |
| `angular-engineer` | angular | Frontend implementation; preloads `angular-architecture` | Read, Grep, Glob, Edit, Write, Bash, Skill |

"Read-only plus run tests" and "edit test files only" cannot be expressed per path in `tools`, because Bash can write. They are enforced by instructions, the guard hook and the main session's `git status` / `git diff --stat` check after every delegation (R6).

## 5. Skills
- **Workflows** (`disable-model-invocation: true`): `factory-onboard`, `-feature`, `-bugfix`, `-review`, `-refactor`, `-test`, `-security`, `-performance`, `-release`. See [commands.md](commands.md).
- Every workflow except onboarding:
  1. **Step 0:** checks for `.factory/config.yaml` first, before anything else
  2. loads `workflow-protocol` (P1–P9), which defines profiles, run folders, git preflight, stage selection, delegation briefs and the result format, gates, checkpoints, reports and engineering rules
- **Shared skills (9):** requirements-analysis, technical-design, code-review, debugging-rca, testing-strategy, security-review, performance-analysis, cicd-docker-review, reporting.
- **Java:** java-profile, java-spring-boot, spring-security, jpa-hibernate-postgres, liquibase-migrations, redis-caching, java-testing, java-build-quality (Maven, Gradle and Docker sections). **Angular:** angular-profile, angular-architecture, angular-forms-http, angular-testing, angular-quality.
- All skills follow the project's detected versions and patterns, and never upgrade.

## 6. Safety (details: [safety.md](safety.md))
1. **Permission rules**, proposed by onboarding: deny reading or editing secret files; ask before commit, push, merge, rebase, hard reset, clean, PR create/merge, docker push, kubectl, helm, terraform apply/destroy, `rm -r`, and the profile publish/deploy/install commands.
2. **Hooks:**
   - `PreToolUse` on `Read|Write|Edit|MultiEdit|NotebookEdit|Bash|PowerShell` → `guard.sh` (fails closed). It blocks:
     - secret files
     - writes outside the project (temp and `~/.claude` allowed)
     - destructive shell patterns and force pushes
   - `PostToolUse` on `Write|Edit|MultiEdit` → `format.sh`. It runs only the project's own formatter, if configured.
3. **Checkpoints:** a workflow ends its turn with *"Reply `approve` to continue…"*. Only an explicit approval continues.
4. **Reports:** gate output is redacted, and every run folder is secret-scanned before the report is final.

## 7. Gate runner
`factory-gates <run-dir> [gate…]` (`scripts/run-gates.sh`) is bash plus POSIX awk (D4). It:
- parses `gates:` (restricted YAML subset, rejected with a line number on error)
- runs each gate with `bash -c` from the project root and records its status:

  | Condition | Status |
  |---|---|
  | `manual: true` | `manual_review` |
  | `command: null` | `not_configured` |
  | `skip: "<reason>"` | `skipped` |
  | an executable in `requires:` is missing | `skipped` |
  | otherwise | the command's result: `passed` or `failed` |

- writes `gates.json` (with redacted command, exit code, duration, reason and output tail) and `gate-logs/<gate>.log`

Exit codes: 0 passed, 1 a required gate failed, 2 incomplete (a required gate did not pass for another reason), 3 config error. `factory-gates --check <file>` validates a config without running it.

## 8. Config schema
See [configuration.md](configuration.md). Summary: `version, project, profiles, modules, paths, versions, main_branch, gates, formatters, approvals`. There is no coverage threshold key (D6).

## 9. Orchestration flow (`/factory-feature`)
```mermaid
flowchart TD
  U[/factory-feature req/] --> C{config.yaml?}
  C -- no --> X[Stop: run /factory-onboard]
  C -- yes --> WP[Load workflow-protocol + profiles]
  WP --> G[Git preflight: dirty tree? ask]
  G --> R[Create run folder]
  R --> PA[product-analyst: ACs + questions]
  PA -->|blocking questions| Q[Ask user]
  PA --> AR[architect: impact + plan]
  AR --> P[Main writes plan.md]
  P --> CA{{Checkpoint A: approve plan?}}
  CA -- approve --> IM[Engineer agent per profile, disjoint files]
  IM --> TE[test-engineer]
  TE --> GR[factory-gates → gates.json]
  GR --> RV[code-reviewer + security-reviewer: diff + plan + ACs only]
  RV -->|findings| FX[Fix → re-run affected gates]
  FX --> RP
  RV -->|clean| RP[report.md from gates.json + findings; secret scan]
  RP --> CB{{Checkpoint B: summary + proposed commit message}}
```

## 10. Deliberate simplifications
- No orchestrator agent: workflows orchestrate in the main session, the only place that can ask the user.
- No DevOps, DB or docs agents: these are skills.
- Only `secret-scan` is a built-in gate; dependency scans are profile gates.
- Gates run sequentially, with no per-gate timeout; the Bash tool timeout bounds a run.
- No YAML library: a restricted subset instead. No `!` shell injection in skills. No `commands/` folder. No future-technology stubs.

## 11. Risks (status after validation)
| # | Risk | Status |
| --- | --- | --- |
| R1 | Project `enabledPlugins: false` might not override a user-scope install | **Validated**: it does |
| R2 | No Docker | Testcontainers ITs skip themselves; Docker gates `skipped` via `requires: [docker]` |
| R3 | No system Maven or Gradle | Wrappers used (approved, D7) |
| R4 | Bash on Windows | Git Bash. Short (8.3) and MSYS paths are canonicalised in the guard |
| R5 | Headless validation uses subscription quota | Scenarios cap turns; each run is listed in the validation report |
| R6 | Prompt-level controls are not hard boundaries | Diff checks after delegation; guard for the hard cases; see safety.md |
| R7 | Paths with spaces | Quoted everywhere; tested (`my project` fixture) |
| R8 | Review detection below 100 % | Reported per defect in validation-report.md |
