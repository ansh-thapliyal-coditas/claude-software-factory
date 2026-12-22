---
name: angular-testing
description: Factory conventions for testing Angular code with the runner the project already uses (Vitest through the Angular CLI, Karma/Jasmine or Jest, plus Cypress or Playwright for E2E). Covers TestBed setup, HTTP and router testing, signals and zoneless components, and the single-spec commands. Use when writing, running or reviewing Angular tests.
---

# Angular testing

**Use the runner and style the project already uses.** Never add or switch a test runner. Run commands are in the `angular-profile` routing.

## Runner notes
| Runner | Spec API | Notes |
|---|---|---|
| Vitest (`@angular/build:unit-test`) | `describe/it/expect`, `vi.fn()`, `vi.spyOn` | the DOM environment comes from config (jsdom or happy-dom); no browser needed |
| Karma + Jasmine | `jasmine.createSpyObj`, `spyOn` | needs Chrome or Chromium; use `--browsers=ChromeHeadless` in CI |
| Jest | `jest.fn()` | via `@angular-builders/jest` or jest-preset-angular |
Copy the mocking idiom from a neighbouring spec. `vi.fn` and `jasmine.createSpy` are not interchangeable.

## Setup patterns (modern standalone apps)
```ts
await TestBed.configureTestingModule({
  imports: [BookList],                                   // standalone component under test
  providers: [
    provideHttpClient(), provideHttpClientTesting(),     // HTTP via HttpTestingController
    provideRouter([]),                                   // router-dependent code
    { provide: BookService, useValue: bookServiceStub }, // stub collaborators at the boundary
  ],
}).compileComponents();
```
- **Zoneless apps:** after changing state, call `await fixture.whenStable()` (and `fixture.detectChanges()` where the project does). Do not rely on zone-based `fakeAsync` unless the project uses zone.js.
- **Signals:** set inputs with `fixture.componentRef.setInput('name', value)`; read signal values directly in assertions.
- **HTTP:** `httpTesting.expectOne({ method: 'GET', url: '/api/books?q=x' }).flush(body)`; finish with `httpTesting.verify()`.
- **Guards and interceptors:** `TestBed.runInInjectionContext(() => guard(route, state))`.

## What to test
- Components: rendering for the main states (loading, empty, data, error), user interactions (clicks, input, submit), and the outputs emitted. Query by role, label or text, or by `data-testid` if the project uses it, not by brittle CSS chains.
- Forms: each validator, the disabled submit while invalid or pending, and the payload sent.
- Services: the URL, method, parameters, body, and the error propagation.
- Security-relevant UI logic: a guard redirects unauthenticated or unauthorised users; the interceptor adds the auth header only for the API origin.
- A regression spec for each bug fix, failing before the fix.

## Never
Skip specs (`xit`, `it.skip`, `xdescribe`), weaken expectations, use real timers or sleeps, hit real network endpoints, or add a runner or library without approval. E2E tests run only where the project has them, and need a running app and a browser. Without them, report the E2E gate as skipped.
