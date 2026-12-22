---
name: java-testing
description: Factory conventions for testing Java / Spring Boot code with JUnit 5, Mockito, Spring slice tests (@WebMvcTest, @DataJpaTest), @SpringBootTest, Testcontainers and JaCoCo, including the single-test commands and the Boot 3 vs 4 test API differences. Use when writing, running or reviewing Java tests.
---

# Java testing

Run commands are listed in the `java-profile` routing ("Commands"). **Mirror the project's existing tests**: their location, naming (`*Test` for unit tests, `*IT` for integration tests), assertion library (AssertJ vs Hamcrest) and fixtures.

## Which test type
| Target | Test | Notes |
|---|---|---|
| Service logic | plain JUnit 5 + Mockito (`@ExtendWith(MockitoExtension.class)`) | no Spring context; fast |
| Controller: mapping, validation, status codes, security rules, JSON shape | `@WebMvcTest(XController.class)` + `MockMvc` + `@MockitoBean` services | include the security config (`@Import(SecurityConfig.class)`) if the project's tests do |
| Repository queries and constraints | `@DataJpaTest` (embedded DB, or Testcontainers with `@AutoConfigureTestDatabase(replace = NONE)`) | run Liquibase the same way the project does |
| Wiring and a full flow | `@SpringBootTest` (+ `@AutoConfigureMockMvc`) named `*IT` | one per flow, not one per method |
| Real PostgreSQL/Redis behaviour | Testcontainers, with `@Testcontainers(disabledWithoutDocker = true)` | skipped (not failed) without Docker; report it as not verified |

## Version notes
- Boot 3.4+ / 4.x: `@MockitoBean` and `@MockitoSpyBean` (`org.springframework.test.context.bean.override.mockito`). `@MockBean` is deprecated in 3.4 and removed in 4.
- Boot 4 moved the slice-test packages, for example `org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest`. **Copy the imports from an existing test.**
- Testcontainers 2.x renamed its modules and packages (for example `org.testcontainers.postgresql.PostgreSQLContainer`). Follow the existing test, or the version in the build file.
- Use `@ServiceConnection` on containers where Boot supports it, instead of manual `@DynamicPropertySource`.

## Good tests
- Arrange-act-assert; one behaviour per test. Name it `methodOrBehaviour_condition_expectedResult` or follow the project's style.
- Assert the outcome: the response status *and* body fields, the persisted state, or the mocks called with the expected arguments (`verify(repo).save(argThat(...))`).
- Security: test anonymous → 401, wrong role → 403, and right role → success, using `@WithMockUser(roles = "ADMIN")`.
- Validation: one test per constraint group, asserting 400 and the field name.
- Regression test for a bug: name it after the behaviour (`search_matchesTitleSubstring_caseInsensitive`). It must fail before the fix.
- No `Thread.sleep`. Use Awaitility if the project has it. Control time with an injected `Clock`.
- Don't mock what you don't own deeply: mock the repository, not `EntityManager` internals.

## Coverage (JaCoCo)
- The coverage gate runs the project's `jacoco:check` / `jacocoTestCoverageVerification` rules if they exist, and otherwise only reports.
- Use the report (`target/site/jacoco/index.html` or `build/reports/jacoco/`) to find untested **branches and error paths**.

## Never
`@Disabled` or delete a failing test, loosen an assertion to fit the new behaviour, add `@DirtiesContext` everywhere to hide state leaks, or add a new test library (such as Mockk or Spock) without approval.
