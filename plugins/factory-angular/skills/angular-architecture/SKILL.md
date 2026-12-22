---
name: angular-architecture
description: Factory conventions for Angular application structure. Covers standalone components vs NgModules, dependency injection, routing and lazy loading, component design, state management with signals vs RxJS, zoneless change detection and the built-in control flow, always following the project's Angular version and existing patterns. Use when designing, implementing or reviewing Angular code.
---

# Angular architecture

**Rule 0: follow what the project already does**, as long as it is supported in the project's version. Read two neighbouring files before you create one. The defaults below apply only where the project has no convention.

## Version-aware defaults
| Topic | Modern Angular (v17+), when the project already uses it | Older or NgModule projects |
|---|---|---|
| Components | standalone (the default since v19, so `standalone: true` is not needed) | declare in the existing NgModule |
| Control flow | `@if`, `@for (… ; track item.id)`, `@switch` | `*ngIf`, `*ngFor` with `trackBy` |
| DI | the `inject()` function | constructor injection, if that is the project's style |
| Inputs and outputs | `input()`, `input.required()`, `output()`, `model()` | `@Input()`, `@Output()` |
| Change detection | zoneless (`provideZonelessChangeDetection`) if the app is zoneless; signals make it work | zone.js with `OnPush` |
| Naming | CLI v20+ style (`book-list.ts`, class `BookList`) **if the project uses it** | `book-list.component.ts`, `BookListComponent` |
Never mix styles within a feature. Never migrate a feature's style without approval.

## Structure
- Feature folders (`books/`, `auth/`) with their own routes file. Cross-cutting services, interceptors and guards live in `core/`. Reusable presentational pieces live in `shared/` only if the project already has that folder.
- **Lazy-load feature routes** (`loadChildren` / `loadComponent`).
- Smart (container) components talk to services and hold state. Presentational components take inputs, emit outputs and contain no services.
- Services are `providedIn: 'root'` unless they are scoped to a route (route `providers`).

## State: signals vs RxJS
- **Signals** for synchronous UI state: `signal`, `computed`, `effect` (effects are for side effects only, never for deriving state). Use `linkedSignal` or `resource` only if the version supports them and the project uses them.
- **RxJS** for asynchronous streams and events: HTTP, debounced search, websockets. Convert at the boundary with `toSignal()` / `toObservable()`, or the `async` pipe in templates.
- Never `subscribe` inside a component without cleanup. Use `takeUntilDestroyed()`, the `async` pipe or `toSignal`. Avoid nested subscribes; use `switchMap` or `concatMap`.
- NgRx or other stores: use them only if they are already present, and follow their existing slice patterns.

## Templates
- Keep logic out of templates. Use `computed` signals or pure pipes, not method calls that do work on every change-detection run.
- Every `@for` has `track` with a stable ID.
- Use interpolation and property binding, which are auto-escaped. Raw HTML rules are in `angular-quality`.

## Review checklist
- [ ] Matches the project's component, DI, naming and control-flow style
- [ ] Feature routes are lazy, and guards are applied where the siblings have them
- [ ] No unmanaged subscriptions; no state derived in an `effect`
- [ ] `track` or `trackBy` on lists; no heavy template method calls
- [ ] No new dependency or upgrade
