---
name: jpa-hibernate-postgres
description: Factory conventions for Spring Data JPA / Hibernate on PostgreSQL. Covers entity design, fetching strategy and N+1 prevention, transactions, indexing, pagination and query review. Use when writing or reviewing entities, repositories or queries, or in performance reviews of the data layer (module "postgresql").
---

# JPA / Hibernate / PostgreSQL

## Entity design
- Entities are not API types. Keep them in the persistence or domain package.
- IDs: follow the project (identity or sequence). With a sequence, set an `allocationSize` that matches the DB sequence increment.
- `equals`/`hashCode`: use the ID only, handle null for transient entities, or don't override. Never include lazy associations. No Lombok `@Data` on entities.
- **All associations LAZY** (`@ManyToOne(fetch = LAZY)`; the to-many side is lazy by default). Fetch what a use case needs explicitly.
- Bidirectional associations: keep both sides in sync with helper methods. Prefer unidirectional `@ManyToOne` unless the collection is really needed.
- Column constraints mirror the migration (`nullable`, `length`, `unique`). The migration is the source of truth (`ddl-auto: validate`).

## Fetching and N+1
N+1 means 1 query for the parents plus 1 per parent to touch a lazy association, usually inside a loop or during DTO mapping.

Fix it by fetching what the use case needs:
- an `@EntityGraph(attributePaths = "author")` on the repository method
- `join fetch` in JPQL. Never fetch-join two collections at once (Cartesian product), and with paging, fetch-join only to-one associations.
- a DTO projection (`select new ...Dto(...)`, or an interface or record projection) for read-only lists
- `@BatchSize` or `hibernate.default_batch_fetch_size` as a broad mitigation

How to detect it: a test with `spring.jpa.properties.hibernate.generate_statistics=true` and an assertion on the query count, or SQL logging (`logging.level.org.hibernate.SQL=debug`) during a slice test.

## Transactions
- Put `@Transactional` on the service layer, with `readOnly = true` for reads (Hibernate skips dirty checking).
- No remote calls (HTTP, messaging) inside long transactions. With `open-in-view: false`, lazy loading outside a transaction throws: fetch in the service.
- Use optimistic locking (`@Version`) for entities edited concurrently. Handle `OptimisticLockingFailureException` by returning 409.

## Queries and pagination
- Never use `findAll()` on unbounded tables in request paths. Use `Pageable` with a maximum page size, and sort only on allowed, indexed fields.
- Derived query names for simple cases; JPQL or `@Query` for joins; native SQL only with a reason, and **always with bind parameters**. Never concatenate strings into a query.
- `LIKE '%x%'` / `Containing` cannot use a B-tree index. For PostgreSQL see [postgresql.md](postgresql.md) (trigram).
- Bulk updates: `@Modifying` queries, then clear the persistence context, or use batch inserts (`hibernate.jdbc.batch_size` with a sequence ID).

## Indexing checklist (review every new query)
- Each foreign key column used in joins has an index, which PostgreSQL does not create automatically.
- Filter, sort and unique columns are indexed. Composite index order follows the equality columns first, then range or sort.
- The index is created in a migration (Liquibase), not by Hibernate.

PostgreSQL specifics are in [postgresql.md](postgresql.md).
