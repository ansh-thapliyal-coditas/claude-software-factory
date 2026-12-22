# Tasks — full-stack sample

A small task tracker: Spring Boot REST API (`backend/`) + Angular SPA (`frontend/`).

| Part     | Stack                                                                                       |
|----------|---------------------------------------------------------------------------------------------|
| backend  | Spring Boot 4.2, Java 21, Gradle (Groovy DSL), JPA + Liquibase, PostgreSQL, Redis cache, JaCoCo |
| frontend | Angular 21, signals, reactive forms, Vitest (jsdom), angular-eslint                          |

## Prerequisites

- JDK 21 (Gradle is provided by the wrapper — no system Gradle needed)
- Node 24 / npm 11
- PostgreSQL and Redis for running the backend (or Docker, see below)

## Backend

Configuration comes from environment variables; there are **no default credentials** in `application.yml`.

| Variable         | Default                                  |
|------------------|------------------------------------------|
| `DB_URL`         | `jdbc:postgresql://localhost:5432/tasks` |
| `DB_USERNAME`    | *(empty)*                                |
| `DB_PASSWORD`    | *(empty)*                                |
| `REDIS_HOST`     | `localhost`                              |
| `REDIS_PORT`     | `6379`                                   |
| `REDIS_PASSWORD` | *(empty)*                                |
| `CACHE_TTL`      | `10m`                                    |

```bash
cd backend
DB_USERNAME=tasks DB_PASSWORD=<your-password> ./gradlew bootRun
```

The API listens on `http://localhost:8080`:

| Method | Path                         | Description                     |
|--------|------------------------------|---------------------------------|
| GET    | `/api/tasks[?status=TODO]`   | List tasks, optional status filter (`TODO`, `IN_PROGRESS`, `DONE`) |
| GET    | `/api/tasks/{id}`            | Get one task (cached in Redis)  |
| POST   | `/api/tasks`                 | Create a task                   |
| PUT    | `/api/tasks/{id}`            | Update a task (evicts cache)    |
| DELETE | `/api/tasks/{id}`            | Delete a task (evicts cache)    |

Errors are returned as RFC 9457 `application/problem+json`. CORS allows only `http://localhost:4200`.
Health: `GET /actuator/health`.

### Backend tests

```bash
cd backend
./gradlew build          # compile, run all tests, JaCoCo report
./gradlew test           # tests only
```

Tests need neither PostgreSQL nor Redis: they use H2 (PostgreSQL mode) and a simple in-memory cache
(`src/test/resources/application-test.yml`). `TaskPostgresContainerTest` runs against a real PostgreSQL via
Testcontainers and is **skipped automatically when Docker is not available**.
Coverage report: `backend/build/reports/jacoco/test/html/index.html`.

## Frontend

```bash
cd frontend
npm install
npm start        # ng serve on http://localhost:4200, proxies /api -> http://localhost:8080 (proxy.conf.json)
npm run build    # production build into dist/
npm test -- --watch=false   # Vitest unit tests, headless (jsdom)
npm run lint     # angular-eslint
```

## Docker Compose (local use)

`docker-compose.yml` starts PostgreSQL, Redis and the backend (built from `backend/Dockerfile`).

```bash
docker compose up --build
```

> **Local development only:** the compose file falls back to a throwaway password
> (`${POSTGRES_PASSWORD:-devpassword}`) so it works out of the box. Export `POSTGRES_PASSWORD`
> (and optionally `POSTGRES_USER`) to override it. Never use this default outside your machine.

Then run the frontend with `npm start` as above.

## Troubleshooting

On some Windows machines Java cannot create AF_UNIX sockets in the default temp folder, which makes
Gradle fail with `Could not connect to the Gradle daemon ... Unable to establish loopback connection`.
Point the JDK at another directory, e.g.:

```bash
export JAVA_TOOL_OPTIONS="-Djdk.net.unixdomain.tmpdir=$HOME/.gradle"
```
