---
name: testing-strategy
description: Factory rules for deciding what to test, at which level, and how to write reliable regression and characterisation tests. Profile test skills supply the frameworks and commands. Use when planning or writing tests (test-engineer agent, /factory-test, test stages of the other workflows).
---

# Testing strategy

## Level selection (lowest level that can catch the defect)
| What changed | Primary test | Add |
|---|---|---|
| Pure logic, mapping, validation rules | unit | — |
| Web/API layer: routing, status codes, serialisation, security rules | framework slice test (web layer only) | — |
| Persistence: queries, mappings, constraints | repository/DB slice test | integration test against the real DB engine if available |
| Cross-layer flow or configuration | one integration test per flow | — |
| UI component behaviour | component test with mocked services | E2E only for critical user journeys, and only if the project already has E2E |

## What every change needs
- **Feature:** at least one test per AC, plus tests for the risky edge cases from the analysis.
- **Bug fix:** a regression test that failed before the fix. Name it after the behaviour, not the ticket number alone.
- **Refactor:** characterisation tests that pass before **and** after.
- **Security rule:** a test that the rule allows the right callers and denies the wrong ones (both sides).

## Rules for reliable tests
- Assert outcomes (values, state, calls with arguments), not merely "no exception".
- Deterministic: no sleeps (use awaits or polling helpers), control time and randomness, no external network.
- Independent: no reliance on test order, and clean up shared state.
- One behaviour per test, with a descriptive name in the project's naming style.
- Use the project's existing helpers, builders and fixtures. Do not create parallel ones.

## Coverage
- Coverage is a gap finder, not a goal. Look for uncovered *behaviour* (branches, error paths), not uncovered lines.
- The factory imposes no threshold. The project's configured threshold, if any, is enforced by its coverage gate.

## Never
Delete, skip, disable or loosen an existing test to make a build pass. Assert on implementation details that a refactor would legitimately change. Add a test framework or library the project does not already use without approval.
