---
name: java-profile
description: Software Factory profile descriptor for Java / Spring Boot backends (profile name "java"). Use during /factory-onboard to detect Java projects, and whenever a factory workflow needs the Java profile's detection rules, gate templates, module map, agent and skill routing, test commands or permission rules.
---

# Java profile descriptor (`java`)

This is the only interface between the factory core and the Java profile: **Detection** and **Gates** are used by `/factory-onboard`, and **Modules** and **Routing** by every workflow, and **Scaffold** by `/factory-new`.
Profile-wide rules:
- Follow the project's versions: Java release, Spring Boot generation (3.x vs 4.x), test libraries. **Never upgrade** as part of another task.
- Use the project's build tool and its wrapper (`./mvnw`, `./gradlew`). Never switch build tools.

## Detection
### Profile applies when
At least one of these exists (depth ≤ 3, not ignored by git): `pom.xml`, `build.gradle`, `build.gradle.kts`, or `settings.gradle(.kts)` with `src/main/java`. Record each hit as evidence.

### Path (`paths.java`)
The directory containing the build file that owns `src/main/java`. For multi-module builds, use the **root** build directory and list the modules in the report. Several independent roots → ask the user which one(s).

### Build tool → module `maven` or `gradle`
| Evidence | Module | Command prefix |
|---|---|---|
| `pom.xml` + `mvnw` | maven | `cd <path> && ./mvnw -B` (or `./mvnw -B` when the path is the root) |
| `pom.xml`, no wrapper | maven | `cd <path> && mvn -B`, plus `requires: [mvn]` on every gate |
| `build.gradle*` + `gradlew` | gradle | `cd <path> && ./gradlew` |
| `build.gradle*`, no wrapper | gradle | `cd <path> && gradle`, plus `requires: [gradle]` |
| both Maven and Gradle files | — | **ask** which one is authoritative |

### Versions (`versions:`), read and never guessed
- `java`: Maven `<java.version>` / `maven.compiler.release` / `<release>`; Gradle `JavaLanguageVersion.of(N)` / `sourceCompatibility`. Otherwise record `unknown` and ask.
- `spring_boot`: Maven parent `spring-boot-starter-parent` version, or the BOM; Gradle `id 'org.springframework.boot' version '…'`, or the version catalog `gradle/libs.versions.toml`.
- Optionally: `testcontainers`, `liquibase`, if versions are pinned.

### Modules
| Module | Evidence (dependency or file) |
|---|---|
| postgresql | `org.postgresql:postgresql` dependency, or a `jdbc:postgresql:` URL in `application*.yml/properties` |
| liquibase | `liquibase-core` dependency, or `db/changelog/` |
| redis | `spring-boot-starter-data-redis`, `lettuce`, `jedis`, or `spring.data.redis` config |
| docker | a `Dockerfile` in `<path>` or the repo root that builds this app (it references the jar or the build), or a compose file with this service |

Detected but **not supported yet** (report only, never activate): Flyway, MySQL/MariaDB, MongoDB, Kafka, RabbitMQ, Kubernetes manifests.

### Other facts to record (report only)
- Spring Security present (`spring-boot-starter-security`). This drives the routing of `spring-security`.
- Test stack: JUnit 5, Mockito, Testcontainers, the failsafe plugin or an `integrationTest` task, `*IT` naming.
- Quality plugins **already configured**: JaCoCo (and whether `check` rules exist), Spotless, Checkstyle, PMD, SpotBugs, OWASP dependency-check, Sonar (`sonar-project.properties`, or the `org.sonarqube` plugin or `sonar-maven-plugin`).
- **Formatter**: only if Spotless (or a similar formatter plugin) is configured. Propose
  `java: { match: "<path>*.java", command: "cd <path> && ./mvnw -B -q spotless:apply" }` (Gradle: `./gradlew spotlessApply -q`).
  With no formatter configured, propose none.

## Gates
Replace `<P>` with the command prefix from Detection (for example `cd backend && ./mvnw -B`), `<path>` with `paths.java`, and `<name>` with the project name. Add a gate **only when its precondition holds**. Gates run in file order, so keep this order: the coverage check needs the test run before it.

### Maven
| Gate | Precondition | Line |
|---|---|---|
| java-build | always | `java-build: { command: "<P> -DskipTests package", required: true }` |
| java-test | always | `java-test: { command: "<P> test", required: true }` |
| java-integration-test | failsafe plugin configured | `java-integration-test: { command: "<P> verify", required: true }` (also re-runs unit tests; Maven offers no portable "ITs only" switch) |
| java-coverage | JaCoCo with `check` rules | `java-coverage: { command: "<P> jacoco:check", required: false }` |
| java-coverage | JaCoCo without rules | `java-coverage: { command: "<P> jacoco:report", required: false }` (report only) |
| java-static | PMD / SpotBugs / Checkstyle configured | `java-static: { command: "<P> pmd:check spotbugs:check", required: false }` (only the configured goals) |
| java-depscan | OWASP dependency-check configured | `java-depscan: { command: "<P> org.owasp:dependency-check-maven:check", required: false }` |
| java-depscan | not configured | `java-depscan: { command: null, required: false }` (reported `not_configured`, with a recommendation) |
| java-sonar | Sonar configured | `java-sonar: { manual: true }` (it runs in CI with a token; the factory never handles the token) |

### Gradle
| Gate | Precondition | Line |
|---|---|---|
| java-build | always | `java-build: { command: "<P> assemble", required: true }` |
| java-test | always | `java-test: { command: "<P> test", required: true }` |
| java-integration-test | `integrationTest` task exists | `java-integration-test: { command: "<P> integrationTest", required: true }` |
| java-coverage | `jacocoTestCoverageVerification` configured with rules | `java-coverage: { command: "<P> jacocoTestCoverageVerification", required: false }` |
| java-coverage | JaCoCo without rules | `java-coverage: { command: "<P> jacocoTestReport", required: false }` |
| java-static | the plugin applied | `java-static: { command: "<P> pmdMain spotbugsMain", required: false }` (only the configured tasks) |
| java-depscan | `org.owasp.dependencycheck` applied | `java-depscan: { command: "<P> dependencyCheckAnalyze", required: false }` |
| java-depscan | not configured | `java-depscan: { command: null, required: false }` |

### Module docker
| Gate | Line |
|---|---|
| java-docker | `java-docker: { command: "docker build -t <name>-java:factory <dockerfile dir>", required: false, requires: [docker] }` |

### Notes
- Never add plugins to the build just to make a gate possible. A missing tool gives a `not_configured` gate plus a recommendation in the onboarding report.
- Integration tests that need Docker (Testcontainers) are expected to be skipped by the test framework when Docker is absent (`disabledWithoutDocker`). The gate still passes, and the report notes the skipped tests.
- Add `requires: [docker]` to an integration-test gate only if those tests *fail*, rather than skip, without Docker.

## Modules
A module is active only when it is listed in `modules:` in `.factory/config.yaml`. Load a module's skills or references **only** when it is active.

| Module | Load | When |
|---|---|---|
| maven | `java-build-quality` (Maven section) | build, dependency or plugin questions; gates |
| gradle | `java-build-quality` (Gradle section) | same |
| postgresql | `jpa-hibernate-postgres` (incl. postgresql.md) | entity, repository, query or index work; performance |
| liquibase | `liquibase-migrations` | any schema change; migration review; release |
| redis | `redis-caching` | cache annotations, `RedisTemplate`, cache config; performance |
| docker | `java-build-quality` (Docker section), plus the core `cicd-docker-review` | Dockerfile/compose changes; release |

## Routing
`<path>` = `paths.java`. "+modules" means: also load the skills of the active modules that apply to the stage (see Modules).

### Agents
- Implementation: **`java-engineer`** (plugin agent `factory-java:java-engineer`).
- Tests, reviews and design use the core agents with the skills below.

### Skills per stage
| Stage | Skills to load |
|---|---|
| design / architect | `java-spring-boot`, +modules; `spring-security` if Spring Security is present or the change touches auth |
| implement | `java-spring-boot`, +modules; `spring-security` if auth is touched |
| test | `java-testing` |
| code review | `java-spring-boot`, `java-testing`, +modules |
| security | `spring-security`, `java-build-quality` (dependency scanning) |
| performance | `jpa-hibernate-postgres` (if postgresql), `redis-caching` (if redis), `java-spring-boot` |
| migration review | `liquibase-migrations` (if liquibase) |
| release | `java-build-quality`, `liquibase-migrations` (if liquibase) |

### Source layout (defaults; confirm in the project)
- Main code: `<path>src/main/java`, resources: `<path>src/main/resources`
- Tests: `<path>src/test/java`, test resources: `<path>src/test/resources`
- Migrations (liquibase): `<path>src/main/resources/db/changelog/**`

**Test sources** (ALLOWED CHANGES for test-engineer): `<path>src/test/**`, plus `<path>src/integrationTest/**` if present.

### Commands
| Purpose | Maven | Gradle |
|---|---|---|
| single unit test | `cd <path> && ./mvnw -B test -Dtest='Class#method' -Dsurefire.failIfNoSpecifiedTests=false` | `cd <path> && ./gradlew test --tests 'pkg.Class.method'` |
| single integration test | `cd <path> && ./mvnw -B verify -Dit.test='ClassIT' -Dtest='none' -Dsurefire.failIfNoSpecifiedTests=false` | `cd <path> && ./gradlew integrationTest --tests 'pkg.ClassIT'` |
| compile only | `cd <path> && ./mvnw -B -q compile test-compile` | `cd <path> && ./gradlew compileJava compileTestJava -q` |
| dependency tree | `cd <path> && ./mvnw -B -q dependency:tree` | `cd <path> && ./gradlew dependencies --configuration runtimeClasspath` |

Use `mvn` or `gradle` instead of the wrapper only when the project has no wrapper.

### Gates by purpose
- Test gates: `java-test`, `java-integration-test`, `java-coverage`
- Dependency scan: `java-depscan`
- Build: `java-build`; Docker: `java-docker`

### Permission rules (added to the onboarding settings proposal)
```json
{ "ask": ["Bash(./mvnw deploy *)", "Bash(mvn deploy *)", "Bash(./mvnw release:*)", "Bash(./gradlew publish *)", "Bash(gradle publish *)"] }
```

### Approval triggers specific to Java
- A new Liquibase changeset → `schema_changes`
- A new `<dependency>` or `implementation(...)` → `new_dependencies`
- A change to a controller request mapping, a request/response DTO, or a `@RestControllerAdvice` error format → `public_api_changes`
- `SecurityFilterChain`, method-security annotations, password encoding or JWT config → `security_sensitive`

## Scaffold
Used only by `/factory-new`, for a project that does not exist yet. Every choice here goes into `docs/design.md` and is approved before anything is generated.

### Choices to propose
- **Path:** `backend/` when there is also a frontend, otherwise `./`.
- **Versions:** take them from the generator, never from memory: `curl -sS -H "Accept: application/json" https://start.spring.io/`. Use its default Spring Boot version (a release, not SNAPSHOT, M or RC) and the JDK installed on the machine (`java -version`), if that Boot version supports it.
- **Build tool:** Gradle or Maven, always with the wrapper. If the client has no preference, propose Maven.
- **Dependencies:** only what the approved design needs. Usual ids: `web`, `validation`, `actuator`; `data-jpa`, `postgresql`, `liquibase`, `h2` for a database; `security` for logins; `data-redis`, `cache` only for a stated caching need. Take the ids from the metadata above.

### Generate
```bash
curl -sS -f -o <RUN_DIR>/starter.zip "https://start.spring.io/starter.zip?type=<maven-project|gradle-project>&language=java&bootVersion=<v>&javaVersion=<n>&groupId=<g>&artifactId=<a>&name=<a>&packageName=<g>.<a>&dependencies=<ids>"
unzip -q <RUN_DIR>/starter.zip -d <path>
```
If the generator cannot be reached, stop and tell the user. Do not hand-write a wrapper.

### Minimal content (nothing from the backlog yet)
- `application.yml`: every connection value and password comes from an environment variable. No password has a default.
- **The app starts and its tests pass without a local database:** with a database, a `test` profile uses H2 in PostgreSQL mode, with the same Liquibase changelog.
- Liquibase master changelog, with no tables yet. Hibernate `ddl-auto: validate`.
- With `security`: one `SecurityFilterChain` that denies everything except the health endpoint. Login comes from its own backlog feature.
- One error format (`ProblemDetail`) in a `@RestControllerAdvice`.
- JaCoCo, report only, unless the client gave a coverage figure.

### First tests
The application context loads. `GET /actuator/health` returns 200 without a login. With `security`: an unknown path without a login returns 401 or 403.
