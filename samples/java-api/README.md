# library-api

A small library catalogue REST API built with Spring Boot 4.2, Java 21, Spring Data JPA,
Liquibase and PostgreSQL. Endpoints are protected with stateless HTTP Basic authentication.

## Running the tests

```bash
./mvnw verify          # unit + slice tests (Surefire), *IT integration tests (Failsafe), JaCoCo report
./mvnw jacoco:check    # after verify: enforces >= 60% line coverage
```

Unit and integration tests use an in-memory H2 database in PostgreSQL mode (profile `test`).
`PostgresContainerIT` runs against a real PostgreSQL via Testcontainers and is skipped when Docker
is not available. The coverage report is written to `target/site/jacoco/index.html`.

## Running the application

```bash
export DB_PASSWORD=...           # plus DB_URL / DB_USER if not using the defaults
export APP_USER_PASSWORD=...
export APP_ADMIN_PASSWORD=...
./mvnw spring-boot:run
```

Add `-Dspring-boot.run.profiles=dev` to load dummy sample data (Liquibase context `dev`).

| Variable | Default | Purpose |
|---|---|---|
| `DB_URL` | `jdbc:postgresql://localhost:5432/library` | JDBC URL |
| `DB_USER` | `library` | Database user |
| `DB_PASSWORD` | _(empty)_ | Database password |
| `APP_USER_USERNAME` / `APP_USER_PASSWORD` | `user` / _(generated)_ | Read-only user (role `USER`) |
| `APP_ADMIN_USERNAME` / `APP_ADMIN_PASSWORD` | `admin` / _(generated)_ | Admin user (roles `USER`, `ADMIN`) |
| `LIQUIBASE_CONTEXTS` | `default` | Liquibase contexts to apply |

If a password variable is not set, a random password is generated at startup (the value is never logged).

## Endpoints

| Method | Path | Role | Description |
|---|---|---|---|
| GET | `/api/books?q=&page=&size=&sort=` | USER | List books, paged. `q` filters by title (case-insensitive contains). |
| GET | `/api/books/{id}` | USER | Get a book |
| POST | `/api/books` | ADMIN | Create a book |
| PUT | `/api/books/{id}` | ADMIN | Update a book |
| DELETE | `/api/books/{id}` | ADMIN | Delete a book |
| GET | `/api/authors` | USER | List authors |
| POST | `/api/authors` | ADMIN | Create an author |
| GET | `/api/authors/{id}/books` | USER | List an author's books |
| GET | `/actuator/health` | public | Health check |

Errors are returned as RFC 7807 `application/problem+json`: 400 (validation), 401/403 (security),
404 (not found), 409 (duplicate ISBN).
