---
name: requirements-analysis
description: Factory conventions for turning a requirement, ticket or user story into testable acceptance criteria, edge cases and open questions. Use when analysing a requirement before design, for example in /factory-feature stage 1 or the product-analyst agent.
---

# Requirements analysis

## Acceptance-criteria rules
- Write each criterion as `AC<n>: Given <state> When <action> Then <observable outcome>`.
- One behaviour per AC. Each must be observable through a public interface: HTTP response, UI state, persisted data, emitted event.
- State outcomes as values: status codes, messages, field names, limits. "Handles errors gracefully" is not an AC. "Returns 409 with problem detail `title: Duplicate ISBN`" is one.
- No implementation detail: no class names, libraries or tables, unless the requirement prescribes them.
- Keep existing behaviour explicit. If the change could alter it, add an AC that keeps it: *"existing clients that … still receive …"*.

## Edge-case checklist (apply each; skip with reason)
| Category | Ask |
|---|---|
| Input | empty, missing, too long, wrong type or format, unicode, whitespace-only, duplicates |
| Boundaries | 0, 1, max, max+1; paging limits; dates at period boundaries and time zones |
| Authorisation | anonymous, wrong role, another user's resource (IDOR) |
| State | not found, already exists, concurrent update, deleted meanwhile |
| Dependencies | DB or cache down, slow or failing downstream, partial failure |
| Volume | large lists or pages, bulk operations |
| Idempotency | retries, double submit |

## Open questions
- **Blocking** means design depends on the answer: the business rule is ambiguous, or the contract or authorisation is undefined. These are asked before design starts.
- **Non-blocking:** write the assumption you will use (`Assume: …`). The plan lists all assumptions for approval at Checkpoint A.

## Anti-patterns
- Copying the ticket text as the AC.
- Inventing scope (a "nice to have" turned into an AC).
- ACs that only a code reader could verify.
