---
name: redis-caching
description: Factory rules for Spring caching with Redis. Covers what to cache, key design, TTLs, invalidation on writes, serialisation pitfalls, failure behaviour and testing. Use when adding or reviewing @Cacheable / @CacheEvict, RedisTemplate usage or cache configuration (module "redis").
---

# Redis caching

## Decide before caching
Cache only when there is evidence (read frequency, latency) and the data tolerates staleness for the TTL. Do not cache:
- per-user secrets or tokens under shared keys
- large unbounded collections
- data that must be strongly consistent, such as balances or stock

## Rules
- **Every cache has a TTL** (`RedisCacheConfiguration.entryTtl`, per cache name if they differ). A cache with no TTL is a finding.
- **Invalidate on every write path:** `@CacheEvict` or `@CachePut` on update and delete, and evict list caches when an item changes. Use `@Caching` for several caches. Writes that bypass the service, such as batch SQL, must evict too.
- **Keys:** explicit and stable, for example `@Cacheable(cacheNames = "books", key = "#id")`. Never rely on the default `SimpleKey` with complex arguments. Include the tenant or user in the key for scoped data.
- **Cache DTOs or immutable records, not JPA entities.** Entities carry lazy proxies, and serialising them can fail or leak.
- **Serialisation:** use a JSON serialiser that the project config defines (Jackson-based) with type information, or per-cache typed serialisers. Avoid JDK serialisation. After changing a cached class, either change the cache name or version, or make the change compatible, because old entries are still in Redis.
- **Proxy limitation:** `@Cacheable` on a method called from the same class (self-invocation), or on a private method, is ignored.
- `sync = true` on hot keys prevents stampedes within one instance.
- **Failure behaviour:** decide whether a Redis outage fails requests or degrades to a cache miss. If it degrades, configure a `CacheErrorHandler` that logs and continues. Never let the default behaviour be accidental.

## Review checklist
- [ ] There is a TTL for every cache name
- [ ] Every mutating path evicts or updates
- [ ] Keys are explicit and include scoping
- [ ] Cached types are DTOs, records or serialisable, and a round-trip test exists
- [ ] There is no self-invocation of cached methods
- [ ] Error-handling behaviour is defined

## Testing
- Unit and slice tests run with `spring.cache.type=simple` (or `none`) so no Redis server is needed. Assert cache hits by verifying the repository is called once for two reads, and assert eviction after an update.
- A serialiser round-trip test covers the configured `RedisSerializer` with a real cached type.
- Testcontainers Redis covers real-Redis behaviour, and is reported as skipped without Docker.
