---
name: angular-forms-http
description: Factory conventions for Angular reactive forms, HttpClient services, functional interceptors, route guards, auth token handling and HTTP error handling. Use when building or reviewing forms, API services, interceptors or guards in an Angular app.
---

# Angular forms and HTTP

## Reactive forms
- Use **typed** reactive forms (`FormBuilder.nonNullable`, `FormControl<string>`), or the project's existing approach (template-driven forms only if the feature already uses them; signal forms only if the project's version and code use them).
- Validators mirror the backend rules (required, max length, pattern, range). Server-side validation errors (400 problem details) are mapped back to the fields or to a form-level error.
- Submit: mark all as touched when invalid, disable the button while the request is pending, and prevent a double submit.
- Show errors only after touch or submit. Each error message is tied to its control with `aria-describedby`.

## HTTP services
- One service per backend resource. Return typed observables (`Observable<Page<Book>>`), and keep models in `*.model.ts` matching the API contract.
- Build URLs from a base (an environment or injection token), and query parameters with `HttpParams`. Never concatenate user input into URLs without encoding.
- Components do not call `HttpClient` directly.
- Cancel stale requests with `switchMap` (for search). Retry only idempotent GETs, and only if the project does.

## Interceptors (functional, `withInterceptors([...])` on modern versions)
- **Auth interceptor:** attach the token **only for your API origin** (check the URL). Never send credentials to third-party hosts.
- **Error interceptor:** map status codes to user messages (401 → re-login, 403 → forbidden, 0/5xx → generic). Do not swallow errors: rethrow with `throwError` after notifying, so callers can react.
- Keep interceptors small and ordered deliberately. Order matters.

## Guards
- Use functional `CanActivateFn` / `CanMatchFn`. Return a `UrlTree` to redirect, not `router.navigate` inside the guard.
- A guard is UX, not security: **the backend must enforce authorisation too**. Reviews check both.

## Token handling
- Prefer the HttpOnly cookie session or BFF pattern if the project has it. Otherwise keep tokens in memory. `localStorage` and `sessionStorage` are readable by any XSS, so flag that in review. Never log tokens.
- Clear auth state on logout and on 401.

## Tests (with `angular-testing`)
Services with `provideHttpClient()` + `provideHttpClientTesting()` + `HttpTestingController`; interceptors with the same, asserting headers and error mapping; guards as plain functions inside `TestBed.runInInjectionContext`; forms through their validity and submit behaviour.
