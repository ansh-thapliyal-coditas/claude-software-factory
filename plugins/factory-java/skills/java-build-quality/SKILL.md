---
name: java-build-quality
description: Factory rules for Java builds and code-quality tooling. Covers Maven and Gradle conventions, dependency management, SonarQube, PMD, SpotBugs and Checkstyle, and dependency vulnerability scanning and remediation. Use for build-file changes, adding or reviewing dependencies, quality and dependency-scan gates, and release checks (modules "maven", "gradle", "docker").
---

# Java build and quality

Module sections are at the end. Apply only the sections for the active modules (`maven`, `gradle`, `docker`).

## Dependencies
- **No new dependency without a justification** in the plan, covering: why, alternatives already on the classpath, licence, and maintenance status. A significant dependency (a new framework, runtime library or anything security-relevant) needs approval (`approvals.new_dependencies`).
- Use the version management the project uses: the Spring Boot BOM or parent, the Gradle version catalog, or `dependencyManagement`. Do not pin versions that the BOM manages.
- Scope correctly: `test` / `testImplementation` for test libraries; `runtimeOnly` for JDBC drivers.
- **Never upgrade** Spring Boot, the Java version, or plugins as a side effect. A version change is its own task with its own approval.

## Vulnerability scanning and remediation
- Scanner order: the project's configured scanner (OWASP dependency-check, Snyk, Sonar SCA), else recommend OWASP dependency-check. The factory never adds a scanner on its own.
- For each finding report: the artifact and version, the advisory ID (CVE or GHSA), the severity, **whether the vulnerable code path is reachable** (a short reason), and the fixed version.
- Remediate in this order:
  1. bump the managed BOM or parent *patch* version, if that brings the fix and the project approves
  2. override the single transitive version in dependency management
  3. exclude the module if it is unused
  4. a documented suppression with evidence and an expiry date
- Never suppress without a reason.

## Static analysis
Run only what the project configures: Checkstyle, PMD, SpotBugs or Sonar. Fix new violations in changed code. Do not bulk-fix legacy violations in unrelated files. Sonar runs in CI with its token. The factory reports the gate as `manual_review` and never handles the token.

## Review checklist for build-file changes
- [ ] Only the intended dependencies or plugins changed (`git diff` of `pom.xml` or `build.gradle*`)
- [ ] Versions come from the BOM or catalog where possible
- [ ] There are no SNAPSHOT or dynamic versions (`+`, `latest.release`) in release branches
- [ ] Test libraries are test-scoped
- [ ] The wrapper version is unchanged unless that was the task

## Maven (module `maven`)
- Use the wrapper: `./mvnw -B` (batch mode, no colour noise). Add `-q` for quiet output in gates when the logs are too large. Never commit a changed `.mvn/wrapper/maven-wrapper.properties` unless upgrading the wrapper was the task.
- Lifecycle: `package` compiles, runs the unit tests and builds the jar; `verify` adds the integration tests (failsafe, `*IT`) and the coverage reports bound to `verify`.
- Running a single test: `-Dtest='Class#method' -Dsurefire.failIfNoSpecifiedTests=false`. For an integration test: `-Dit.test='ClassIT'`.
- Skipping: `-DskipTests` skips running unit and integration tests. `-Dmaven.test.skip=true` also skips compiling them; never use it in gates.
- Dependency insight: `./mvnw -B dependency:tree -Dincludes=group:artifact`.
- Version management: the `spring-boot-starter-parent` or BOM manages versions. Override one managed version with a property (for example `<jackson-bom.version>`) only with a reason.
- Multi-module: build from the root, and select a module with `-pl module -am`.
- Plugins of interest: `jacoco-maven-plugin` (`prepare-agent`, `report`, `check`), `maven-failsafe-plugin`, `spotless-maven-plugin`, `maven-pmd-plugin`, `spotbugs-maven-plugin`, `dependency-check-maven`.
- Offline or CI issues: `-o` uses only the local repository. A corporate proxy or mirror goes in `~/.m2/settings.xml`, which the factory never edits.

## Gradle (module `gradle`)
- Use the wrapper: `./gradlew` (from the build root, or `-p <dir>`). Never change `gradle/wrapper/gradle-wrapper.properties` unless upgrading the wrapper was the task.
- Tasks: `assemble` builds without tests; `test`; `check` runs the tests plus verification tasks; `build` runs assemble plus check. `integrationTest` exists only if the project defines it (a JVM test suite or a source set).
- Running a single test: `./gradlew test --tests 'com.example.FooTest.method'`. Re-run without the cache: `--rerun` (Gradle 7.6+) or `cleanTest test`.
- Dependency insight: `./gradlew dependencyInsight --dependency <name> --configuration runtimeClasspath`.
- Versions: follow the project's style, either the version catalog `gradle/libs.versions.toml` or the Spring dependency-management plugin. Never use dynamic versions.
- Groovy vs Kotlin DSL: edit in the DSL the project uses (`build.gradle` vs `build.gradle.kts`).
- JaCoCo: `jacocoTestReport` (report) and `jacocoTestCoverageVerification` (rules). Wire them with `finalizedBy` or `dependsOn` only as the project already does.
- **Daemon problems on Windows**, such as "Unable to establish loopback connection": the JVM cannot create a Unix-domain socket in the temp directory, which is often a short (8.3) or special-character path. Work around it per machine with `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=<writable simple path>`, or use `--no-daemon`. Do not change the project for it.

## Docker (module `docker`)
Apply the core `cicd-docker-review` checklist, plus these Java specifics:
- Use a multi-stage build: build with a JDK image (`eclipse-temurin:<java>-jdk`) and run with a JRE (`eclipse-temurin:<java>-jre`) or distroless image. The major Java version **matches** `versions.java`.
- Spring Boot layered jars: extract them (`java -Djarmode=tools -jar app.jar extract --layers --launcher` in Boot 3.3+/4, or `layertools` in older versions) and copy the layers dependencies-first for cache efficiency. Follow the project's existing approach.
- The JVM sizes itself to the container: rely on container support, with `-XX:MaxRAMPercentage=75` if the project sets memory options. Never hard-code `-Xmx` larger than the container limit.
- Run as non-root (`USER 1001` or a named user). `EXPOSE` the server port. For a health check, use `/actuator/health` (with liveness and readiness groups if they are enabled).
- No `application-prod.yml` containing secrets is baked into the image. Configuration comes in through environment variables.
- The gate `java-docker` builds the image only (`requires: [docker]`). It never pushes: `docker push` is an `ask` permission and requires approval.
