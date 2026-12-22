---
name: angular-profile
description: Software Factory profile descriptor for Angular frontends (profile name "angular"). Use during /factory-onboard to detect Angular projects, and whenever a factory workflow needs the Angular profile's detection rules, gate templates, agent and skill routing, test commands or permission rules.
---

# Angular profile descriptor (`angular`)

This is the only interface between the factory core and the Angular profile: **Detection** and **Gates** are used by `/factory-onboard`, **Routing** by every workflow, and **Scaffold** by `/factory-new`.
Profile-wide rules:
- **Follow the Angular version and patterns the project already uses**: NgModules vs standalone, zone.js vs zoneless, signals vs RxJS state, the control-flow syntax, and the test runner. **Never upgrade** Angular, TypeScript or tooling as part of another task. No `ng update` without approval.
- Use the project's package manager, as shown by its lockfile: `package-lock.json` → npm, `pnpm-lock.yaml` → pnpm, `yarn.lock` → yarn. The templates below use npm; substitute as needed.

## Detection
### Profile applies when
`angular.json` exists (depth ≤ 3, not ignored by git) **and** the `package.json` next to it lists `@angular/core`. An Nx workspace (`nx.json`, `project.json`) is **not** handled yet: report it and ask.

### Path (`paths.angular`)
The directory containing `angular.json`. If several apps or projects are inside, list them and use the workspace root. Several workspaces → ask.

### Versions (from the `package.json` next to angular.json, using installed versions if `node_modules` exists)
`angular` (`@angular/core`), `typescript`, and the test runner:
| Evidence | Runner |
|---|---|
| `angular.json` test builder `@angular/build:unit-test` (+ `vitest` devDependency) | vitest (Angular CLI) |
| `karma.conf.js` or builder `@angular-devkit/build-angular:karma` | karma (needs a browser) |
| `jest.config.*` or `@angular-builders/jest` | jest |
| `cypress.config.*` / `playwright.config.*` | E2E: cypress / playwright |

Record the facts the skills need: zoneless (`provideZonelessChangeDetection`) or zone.js; standalone vs NgModules; state approach (signals, NgRx, services with RxJS); lint (`lint` script, `eslint.config.*`); formatter (`.prettierrc*` with prettier in devDependencies).

### Modules
The Angular profile has no optional modules yet. A frontend `Dockerfile` (for example nginx) is reported and handled by the core `cicd-docker-review`. Detected but not supported yet: Nx, NgRx-specific conventions (reported only), and SSR (`@angular/ssr`), where the factory follows the existing code without SSR-specific rules.

### Formatter
Only if prettier is configured: `angular: { match: "<path>src/*", command: "cd <path> && npx prettier --write {file}" }`. Note that `{file}` is relative to the project root, so when `<path>` is not the root, use `npx prettier --write ../{file}`, or run from the root with `--prefix`. Otherwise propose none.

## Gates
`<path>` = `paths.angular`, and `<C>` = `cd <path> &&` (empty when the path is the root). Add a gate only when its precondition holds. Keep this order.
| Gate | Precondition | Line |
|---|---|---|
| angular-build | always | `angular-build: { command: "<C> npm run build", required: true }` |
| angular-lint | `lint` script exists | `angular-lint: { command: "<C> npm run lint", required: true }` |
| angular-lint | no lint setup | `angular-lint: { command: null, required: false }` (not_configured; recommend angular-eslint) |
| angular-test | vitest or jest | `angular-test: { command: "<C> npm test -- --watch=false", required: true }` |
| angular-test | karma | `angular-test: { command: "<C> npm test -- --watch=false --browsers=ChromeHeadless", required: true }` (fails without Chrome: confirm a browser is available) |
| angular-coverage | runner supports coverage | `angular-coverage: { command: "<C> npm test -- --watch=false --coverage", required: false }` |
| angular-typecheck | a `typecheck` script exists (otherwise the build type-checks) | `angular-typecheck: { command: "<C> npm run typecheck", required: false }` |
| angular-e2e | cypress/playwright configured | `angular-e2e: { command: "<C> npm run e2e", required: false }` (needs a running app and a browser; often `skip: "runs in CI"`) |
| angular-audit | always | `angular-audit: { command: "<C> npm audit --omit=dev --audit-level=high", required: false }` (needs network) |
| angular-a11y | an a11y tool configured (axe, pa11y, lighthouse-ci) | its script, `required: false`; if none is configured, add no gate and note the gap |

## Routing
### Agents
Implementation uses **`angular-engineer`** (plugin agent `factory-angular:angular-engineer`). Tests, reviews and design use the core agents with the skills below.

### Skills per stage
| Stage | Skills |
|---|---|
| design / architect | `angular-architecture`; `angular-forms-http` if forms, HTTP or guards are involved |
| implement | `angular-architecture`, `angular-forms-http` |
| test | `angular-testing` |
| code review | `angular-architecture`, `angular-testing`, `angular-quality` |
| security | `angular-quality` (frontend security section), `angular-forms-http` (auth, interceptors) |
| performance | `angular-quality` (performance section) |
| release | `angular-quality` |

### Source layout (confirm in the project)
- App code: `<path>src/app/**`; global styles and assets in `<path>src/`
- **Test sources** (ALLOWED CHANGES for test-engineer): `<path>src/**/*.spec.ts`, plus the E2E folder if present (`<path>e2e/**`, `<path>cypress/**`, `<path>tests/**`)

### Commands
| Purpose | Command |
|---|---|
| single spec file (CLI runners) | `cd <path> && npx ng test --watch=false --include='src/app/x/y.spec.ts'` |
| single spec (jest) | `cd <path> && npx jest src/app/x/y.spec.ts` |
| build | `cd <path> && npm run build` |
| lint one file | `cd <path> && npx eslint src/app/x/y.ts` |

### Gates by purpose
Tests: `angular-test`, `angular-coverage` · dependency scan: `angular-audit` · build: `angular-build`, `angular-lint`.

### Permission rules (added to the onboarding settings proposal)
```json
{ "ask": ["Bash(npm publish *)", "Bash(ng deploy *)", "Bash(npx ng deploy *)", "Bash(npm install *)", "Bash(npm uninstall *)", "Bash(ng update *)", "Bash(npx ng update *)"] }
```
(`npm install <pkg>` changes dependencies and therefore needs approval. `npm ci` is fine.)

### Approval triggers specific to Angular
A new `dependencies` or `devDependencies` entry → `new_dependencies`. A change to route guards, interceptors, token handling or `bypassSecurityTrust*` → `security_sensitive`. A change to the shape of a request or response model used against the backend → `public_api_changes` (coordinate with the backend profile).

## Scaffold
Used only by `/factory-new`, for a project that does not exist yet. Every choice here goes into `docs/design.md` and is approved before anything is generated.

### Choices to propose
- **Path:** `frontend/` when there is also a backend, otherwise `./`.
- **Version:** never from memory. `npm view @angular/cli version` gives the current release; `npm view @angular/cli@<v> engines.node` must accept the installed Node (`node -v`). If it does not, take the newest major that does from `npm view @angular/cli dist-tags` (`v<major>-lts`).
- **Extras:** `angular-eslint` for linting. Nothing else (UI library, state library, E2E tool) unless the approved design needs it.

### Generate
```bash
npx -y @angular/cli@<v> new <name> --directory <path> --routing --style css --ssr false --skip-git --skip-install --package-manager npm --defaults
cd <path> && npm install && npx ng add angular-eslint@<Angular major> --skip-confirmation
```
Remove what the generator adds for other tools' AI assistants, if anything, and its demo page content.

### Minimal content (nothing from the backlog yet)
- An app shell: header with the product name, `<router-outlet>`, a home page and a not-found page.
- `provideHttpClient`, with one functional error interceptor that shows a readable message.
- With a backend: a `proxy.conf.json` that sends `/api` to `http://localhost:8080`, wired into `ng serve`.
- `strict` and `strictTemplates` stay on.

### First tests
The shell shows the product name. An unknown URL shows the not-found page. The error interceptor turns a failed request into a message.
