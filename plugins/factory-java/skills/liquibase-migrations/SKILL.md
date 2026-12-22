---
name: liquibase-migrations
description: Factory rules and review checklist for Liquibase database migrations. Covers changeset structure, backward-compatible (expand/contract) changes, rollbacks, contexts, data migrations and lock-safe operations. Use when adding or reviewing a schema change, or in release readiness (module "liquibase").
---

# Liquibase migrations

## Structure
- Follow the project's layout: usually `db/changelog/db.changelog-master.(yaml|xml)` plus one file per change, included in order. Copy the format (YAML or XML) and the naming of existing files (for example `NNN-short-description.yaml`).
- **One logical change per changeset.** Each has a unique `id`, an `author`, and an explicit `rollback`, unless Liquibase can auto-roll it back (createTable, addColumn, createIndex).
- **Never edit a changeset that has been applied** in any shared environment: the checksum fails and environments drift. Add a new changeset instead.
- Use `preConditions` with `onFail: MARK_RAN` for idempotent guards only when the project already does.
- Contexts and labels: seed or test data only with a non-production context (for example `dev`). Production must run with an explicit context list.

## Backward compatibility (expand → migrate → contract)
The previous application version must keep working against the new schema during a rolling deploy.
| Change | Safe sequence |
|---|---|
| Add column | nullable, or with a default → release → backfill → add NOT NULL later |
| Rename column | add the new column → write both → backfill → switch reads → drop the old one in a later release |
| Drop column or table | stop using it in code first (release N) → drop in release N+1 |
| Change type | new column plus backfill, as for a rename |
| Add a unique or FK constraint | check existing data first; add the constraint in its own changeset |

Destructive steps (drop, or a type change with data loss) **require approval** and a data-backup note.

## Lock safety (PostgreSQL)
Large-table indexes use `CREATE INDEX CONCURRENTLY` in a changeset with `runInTransaction: false`. Avoid full-table rewrites in peak paths. Backfill in batches (in a separate changeset or a job), not in one huge UPDATE.

## Review checklist
- [ ] The changeset is included from the master changelog, in the right order
- [ ] The id is unique and the file follows the naming convention
- [ ] There is a rollback, or it is auto-rollbackable. Rollback was exercised when feasible (`./mvnw liquibase:rollback -Dliquibase.rollbackCount=1` against a local DB, or a test)
- [ ] Backward-compatible with the running version (see the table above)
- [ ] Indexes exist for new FK, filter and sort columns
- [ ] Entity mappings match (`ddl-auto: validate` passes in tests)
- [ ] No environment-specific data without a context
- [ ] Applied changesets are untouched (`git diff` shows no edits to existing changesets)

## Testing
The app's test context runs Liquibase on startup against H2 (PostgreSQL mode) or Testcontainers, so a broken changeset fails the integration tests. Behaviour specific to PostgreSQL needs the Testcontainers test, which is reported as skipped without Docker.
