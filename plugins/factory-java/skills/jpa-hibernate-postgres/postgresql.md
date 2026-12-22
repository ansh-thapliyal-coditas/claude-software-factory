# PostgreSQL module reference

- **Types:** `text` or `varchar(n)` per the project; `timestamptz` for instants (map to `Instant` or `OffsetDateTime`); `numeric(p,s)` for money; `uuid`; `jsonb` (Hibernate 6: `@JdbcTypeCode(SqlTypes.JSON)`).
- **Case-insensitive search:** `lower(col) = lower(?)` needs an expression index `create index … on t (lower(col))`. For "contains" (`ILIKE '%x%'`), use the `pg_trgm` extension with a GIN index (`gin (col gin_trgm_ops)`). Enabling an extension is a schema change that needs approval.
- **Indexes on big tables:** `CREATE INDEX CONCURRENTLY` (Liquibase: `runInTransaction="false"` on that changeset) to avoid write locks.
- **Locks:** adding a column with a volatile default, changing a type, or adding a NOT NULL constraint without a default can rewrite or lock the table. Use expand, backfill, then constrain.
- **Sequences:** align `allocationSize` with `INCREMENT BY`.
- **Connections:** keep HikariCP `maximumPoolSize` modest. Set `statement_timeout` or a query timeout for request paths.
- **Tests:** H2 in `MODE=PostgreSQL` approximates PostgreSQL but differs (no `jsonb`, no trigram, different locking). Behaviour that relies on PostgreSQL features needs a Testcontainers `postgres` test. If Docker is unavailable, report it as not verified.
- **Explain:** `EXPLAIN (ANALYZE, BUFFERS)` on a realistic dataset is the evidence for index or performance claims. Never run it against production from the factory.
