---
name: angular-quality
description: Factory checklist for Angular code quality. Covers ESLint and TypeScript strictness, frontend performance (change detection, lists, bundles, lazy loading), accessibility, and frontend security (XSS, DomSanitizer and bypassSecurityTrust, token storage, CSP, dependency audit). Use when reviewing Angular changes, in frontend security or performance reviews, and in release checks.
---

# Angular quality

## Lint and TypeScript
- The project's ESLint config (angular-eslint) is the authority. Fix violations in changed code, and never add `eslint-disable` without a written reason.
- Respect `strict` TypeScript and `strictTemplates`. No `any` (use `unknown` plus narrowing), no non-null `!` to silence the compiler, no `@ts-ignore`.
- Never loosen `tsconfig` strictness or lint rules to make a build pass. That needs approval.

## Frontend security
| Risk | Rule | Severity if violated |
|---|---|---|
| XSS through raw HTML | No `[innerHTML]`, `outerHTML`, `document.write` or `insertAdjacentHTML` with user- or API-controlled data. If HTML is required, use Angular's sanitisation (bind without bypass) or a vetted sanitiser. | blocker |
| Bypassing the sanitiser | `bypassSecurityTrustHtml/Url/ResourceUrl/Script/Style` only on **constant** or fully trusted values, with a comment explaining why | blocker if the data is user-controlled |
| Direct DOM access | `ElementRef.nativeElement.innerHTML = …` or `Renderer2.setProperty(el, 'innerHTML', …)` with data: same as above | blocker |
| URLs | `[href]` or `[src]` from user data are sanitised by Angular; never bypass them. `window.location = userInput` is an open redirect | major |
| Tokens | not in `localStorage` or `sessionStorage` unless the project already accepts that risk; never in URLs or logs | major |
| Secrets | no API secrets in `environment*.ts` (they ship to the browser) | blocker |
| Dependencies | `npm audit` high or critical findings in production dependencies → report the package, the advisory and the fixed version | per advisory |
| Authorisation | guards are UX only; check that the backend enforces the same rule | major if missing |

## Performance
- Lazy-load feature routes, and defer heavy, below-the-fold UI with `@defer` where the version and project support it.
- `track` or `trackBy` on every list; virtual scrolling (CDK) for very long lists if the project has the CDK.
- No expensive method calls or impure pipes in templates; use `computed` signals or pure pipes. Use `OnPush` or zoneless with signals.
- Use `NgOptimizedImage` (`ngSrc`) for images where the project does.
- Watch the bundle budgets in `angular.json`. A budget warning or error in the build output is a finding. Never raise budgets to pass without approval.
- Evidence comes from the `ng build` output (initial and lazy chunk sizes, budget messages) or from the project's own tooling.

## Accessibility
- Use semantic elements (`button` for actions, `a` for navigation) and labels for every form control (`<label for>`, or `aria-label` only if there is no visible label).
- Keyboard: everything clickable is focusable and operable, and focus is visible. Dialogs trap and restore focus.
- Images have `alt`. Colour is not the only signal. Error messages are linked to their fields (`aria-describedby`) and announced (`role="alert"` or a live region).
- Automated checks (axe, pa11y, lighthouse-ci) run only if the project configures them. Otherwise review by checklist and report the automated check as not configured.
