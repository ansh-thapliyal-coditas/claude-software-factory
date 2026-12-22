# Configuration: `.factory/config.yaml`

Written by `/factory-onboard` or `/factory-new` after approval. Edit it by hand when the stack or the gates change. `factory-gates --check .factory/config.yaml` validates the `gates:` and `formatters:` blocks. `factory-gates --config <file> <run-dir>` runs the gates of another file, for example a proposed config.

```yaml
version: 1
project: tasks
profiles: [java, angular]            # each needs an enabled <name>-profile skill
modules: [gradle, postgresql, liquibase, redis, docker]
paths:                               # one key per profile; relative to the root; trailing /
  java: backend/
  angular: frontend/
versions:                            # detected; informational; never upgraded
  java: "21"
  spring_boot: "4.2.0"
  angular: "21.2.27"
main_branch: main
gates:                               # run in this order, from the project root, with bash -c
  secret-scan:      { command: "factory:secret-scan", required: true }
  java-build:       { command: "cd backend && ./gradlew assemble", required: true }
  java-test:        { command: "cd backend && ./gradlew test", required: true }
  java-depscan:     { command: null, required: false }                          # → not_configured
  java-docker:      { command: "docker build -t tasks-java:factory backend", required: false, requires: [docker] }
  angular-test:     { command: "cd frontend && npm test -- --watch=false", required: true }
  angular-coverage: { command: "...", skip: "no coverage provider installed" }  # → skipped
  angular-a11y:     { manual: true }                                            # → manual_review
formatters:                          # optional; only formatters the project already uses
  java: { match: "backend/*.java", command: "cd backend && ./gradlew spotlessApply -q" }
approvals:                           # true = stop and ask before such a change
  schema_changes: true
  new_dependencies: true
  public_api_changes: true
  security_sensitive: true
```

## Syntax
`gates:` and `formatters:` use a **restricted YAML subset**, parsed with awk:
- one entry per line, as a one-line flow mapping `name: { key: value, ... }`
- values are `"double"` or `'single'` quoted strings, bare words, `true`, `false`, `null`, numbers, or `[a, b]`
- comments with `#` are allowed

Anything else is rejected with `config.yaml:<line>: <message>`, and the runner exits 3.

## Gate keys
| Key | Meaning |
|---|---|
| `command` | Shell command, run with `bash -c` from the project root. `null` gives `not_configured`. `factory:secret-scan` runs the built-in scanner. |
| `required` | `true`: the overall result is `failed` (exit 1) if the gate fails, or `incomplete` (exit 2) if it is skipped or not configured |
| `requires` | executables that must be on PATH; if one is missing, the gate is `skipped` with that reason |
| `skip` | a reason string: the gate is `skipped` and not run |
| `manual` | `true` gives `manual_review` (for example Sonar running in CI with a token the factory never handles) |

`gates.json` contains `result`, `summary` (counts per status), and per gate: name, status, required, redacted command, exit code, duration, reason, log path and redacted output tail.

## Formatters
- `match` is a glob on the project-relative path of the edited file.
- `command` may contain `{file}`.
- The first matching formatter runs after Write/Edit (PostToolUse hook).
- A formatter failure is reported but does not block the edit.

Without a `formatters:` block, the hook does nothing.

## Not in the config, on purpose
- **Coverage thresholds:** keep them in the build (for example JaCoCo `check` rules). The coverage gate runs that check (D6).
- **Model or agent settings:** agents inherit the session model.

## Settings proposed by onboarding (`.claude/settings.json`)
- `extraKnownMarketplaces.software-factory`, so teammates can install from the same repo.
- `enabledPlugins`: `factory-core` and the detected profiles `true`, every other `factory-*` plugin `false`.
- `permissions`:
  - **allow:** `factory-gates` and `factory-secret-scan`
  - **deny:** reading or editing secret files
  - **ask:** git history-changing commands, PRs, docker push, kubectl, helm, terraform, `rm -r`, and each profile's publish/deploy/install commands
- Optional, per machine (not committed): `.claude/settings.local.json` with `permissions.additionalDirectories: ["<factory repo>/plugins"]`, so optional skill supporting files can be read without a prompt.
