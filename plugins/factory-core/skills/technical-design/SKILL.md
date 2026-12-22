---
name: technical-design
description: Factory rules for designing a change in an existing codebase, including API design and database design review, impact analysis, risk listing and step plans. Use when planning a feature or refactor (architect agent, /factory-feature stages 2–4, /factory-refactor).
---

# Technical design

## Decision rules
1. **Fit before novelty.** Find 2–3 existing implementations of the same kind (an endpoint, component, migration or job) and copy their structure. A new pattern needs a stated reason.
2. **Smallest design that meets the ACs.** No speculative extension points, flags or abstractions without a current user.
3. **Versions are fixed.** Use only what the project's detected versions support. An upgrade is its own task.
4. **Contracts are expensive.** Prefer additive changes: new optional fields, new endpoints. A breaking change needs a versioning or migration path and an approval.
5. **Steps are independently verifiable.** Each step names its exact files and the AC it serves. Order the steps as data, then domain, then API, then UI, then tests, except when a test-first reproduction is required.

## API design review
- Resource naming and HTTP semantics match the existing endpoints: plural nouns, GET is safe, PUT and DELETE are idempotent, POST creates and returns 201 with a Location header if the project does so.
- Errors use the project's existing error format, for example RFC 7807, with consistent status codes (400 validation, 401/403 auth, 404, 409 conflict, 422 only if already used).
- Pagination, filtering and sorting follow the existing convention. Never return unbounded lists from new endpoints.
- Inputs are validated at the boundary. Outputs are DTOs, never persistence entities.
- Authorisation is stated per endpoint.

## Database design review
- Every new column: nullability, default, type and size, index need (filter, join, sort columns), uniqueness.
- Changes are backward-compatible with the running version (expand, then migrate, then contract). Destructive steps go in a later release.
- A migration exists, is ordered and has a rollback. The profile migration skill gives the specifics.
- Think about data volume: backfills on large tables, and locks.

## Risk list format
`risk | likelihood (L/M/H) | impact (L/M/H) | mitigation | owner step`
Always consider: regression in callers, data migration, security, performance, and rollout or rollback.

## Approval triggers (flag in the plan)
Schema change · public API change · new dependency · authn/authz/crypto change · deletion of data or code paths used by others.
