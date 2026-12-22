---
name: performance-analysis
description: Factory performance method. Covers evidence first, measuring before and after, hot-path identification, common anti-patterns and regression safety. Profile skills add database, cache and frontend specifics. Use for performance reviews and fixes (performance-reviewer agent, /factory-performance, performance stage of /factory-feature).
---

# Performance analysis

## Rules
1. **Evidence first.** Each finding is either *measured* (a command plus its output) or *inferred from code* (a pattern at `file:line` with the scaling argument, for example "1 + N queries for N authors"). Never report vague concerns.
2. **Measure locally and cheaply.** Use existing tests with query logging, existing benchmarks, build stats or bundle reports. Never run load tests against shared environments, and never install profilers without approval.
3. **Before and after.** Every fix is validated with the same measurement before and after. Without a measurement, the improvement is reported as *assumed*.
4. **Correctness first.** An optimisation must keep behaviour (tests green) and must not weaken consistency (cache staleness, transaction isolation) without an explicit decision.

## Hot-path checklist
| Area | Look for |
|---|---|
| Data access | a query or lazy load inside a loop (N+1); `findAll` or unbounded result sets; filters, joins or sorts on non-indexed columns; SELECT * of large blobs; chatty round trips |
| Caching | a cache without TTL or size bound; no eviction on write; caching mutable or user-specific data under shared keys; cache stampede on hot keys |
| Concurrency | blocking I/O on event-loop or reactive threads; lock contention; unbounded thread pools; synchronous fan-out that could be parallel (only where safe) |
| Memory/CPU | loading whole files or tables into memory; repeated parsing or regex compilation in loops; quadratic algorithms on user-sized input |
| Network | missing timeouts; no paging; over-fetching; missing compression for large responses |
| Frontend | rendering large lists without virtualisation or track-by; recalculation in templates; oversized bundles from eager imports; unnecessary change detection |

## Reporting
Each finding gives: location, pattern, expected scaling or impact, how to measure it, the proposed fix, and the risk of the fix.
