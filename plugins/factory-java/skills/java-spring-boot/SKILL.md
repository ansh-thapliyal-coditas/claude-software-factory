---
name: java-spring-boot
description: Factory conventions for Java 21 + Spring Boot backend code. Covers which modern Java features to prefer, layering, DTOs, validation, exception handling and RFC 7807 errors, configuration properties, REST conventions and Spring Boot 3.x vs 4.x differences. Use when designing, implementing or reviewing Spring Boot application code.
---

# Java 21 + Spring Boot conventions

**The project's existing conventions win.** Read two sibling classes before writing a new one. These rules apply where the project has none.

## Version awareness (check before writing)
| Topic | Boot 3.x | Boot 4.x |
|---|---|---|
| Mock beans in slice tests | `@MockitoBean` (3.4+; `@MockBean` deprecated) | `@MockitoBean` only |
| Web slice test import | `org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest` | `org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest` |
| Jackson | `com.fasterxml.jackson` (2.x) | `tools.jackson` (3.x); annotations stay in `com.fasterxml.jackson.annotation` |
| Null-safety | optional | JSpecify `@Nullable`/`@NullMarked` used by Spring APIs |
Always copy imports from existing code in the project, not from memory.

## Java 21: prefer
- `record` for DTOs, value objects, query projections and config groups (`@ConfigurationProperties` records).
- `sealed` interfaces with records for closed result or command hierarchies; `switch` pattern matching over them (exhaustive, so no `default`).
- Pattern matching for `instanceof`; text blocks for multi-line SQL/JSON in tests.
- `var` only when the type is obvious from the right-hand side.
- **Virtual threads only where appropriate:** blocking-I/O-heavy request handling (`spring.threads.virtual.enabled=true`) when the project opts in. Never use them with `synchronized` blocks around I/O (pinning), and never for CPU-bound work. Do not enable them as a side effect.

## Layering
`controller` (HTTP mapping, validation, DTO ↔ domain) → `service` (transactions, business rules) → `repository`. Follow the project's package style (by feature or by layer).
- Controllers never return entities and never contain business logic. Services never take or return HTTP types.
- Constructor injection only (no field `@Autowired`). Keep classes package-private where the project does.
- `@Transactional` on service methods. Mark reads `readOnly = true`. No transactions in controllers.

## DTOs and validation
- Request and response records per use case. Mapping is explicit (a static factory such as `BookResponse.from(book)`, or the project's existing mapper, for example MapStruct if it is already used).
- Bean Validation on request records (`@NotBlank`, `@Size`, `@Pattern`, `@Positive`); `@Valid` on the controller parameter. Cross-field rules go in the service and are reported as 400/409.

## Errors
- Use one `@RestControllerAdvice`. Prefer `ProblemDetail` (RFC 7807) if the project uses it, or if it has no format yet.
- Map: validation → 400 (with field errors), missing resource → 404, conflict or duplicate → 409, auth → 401/403 (via the security config).
- Domain exceptions are specific (`BookNotFoundException`) and unchecked. **Never swallow** an exception (an empty catch, or catch-log-return-null). Never leak stack traces or SQL in responses.
- Map a `DataIntegrityViolationException` from a unique constraint to 409. A check-then-insert pattern is not enough on its own because of races.

## Configuration
- Use `@ConfigurationProperties` (records) for groups of settings, with `@Validated`.
- Secrets come only from environment or a secret store: `${DB_PASSWORD}` with **no literal default**. Never log config values that may be secrets.
- Profiles (`application-<profile>.yml`) hold environment differences. `spring.jpa.open-in-view: false`.

## REST conventions
Plural nouns. `POST` → 201 plus `Location`. `PUT` is a full update, `PATCH` a partial one only if the project uses it. `DELETE` → 204. Paged lists use the project's page shape and a max page size. Do not expose `Page` internals unless the project already does.

Detailed good and bad examples: [examples.md](examples.md).
