---
name: spring-security
description: Factory conventions and review checklist for Spring Security. Covers SecurityFilterChain configuration, JWT and OAuth2 resource servers, method security, password storage, CORS and CSRF decisions, and the common misconfigurations. Use when implementing or reviewing authentication or authorisation in a Spring Boot service, or in Java security reviews.
---

# Spring Security

## Configuration rules
- Use the component-based `SecurityFilterChain` bean (there is no `WebSecurityConfigurerAdapter` in current versions) and the lambda DSL.
- **Deny by default:** end the matchers with `.anyRequest().authenticated()` or `.denyAll()`. If you use `denyAll()`, permit the error dispatch (`.dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()`, or permit `/error`). Otherwise error responses become empty 401/403s.
- Order matchers from most to least specific. Use path patterns that match the actual mappings: `/api/books/**` does not cover `/api/books`, so add both or use the method-level form.
- Use one style for endpoint rules and follow the project's choice: URL matchers *or* `@PreAuthorize` (with `@EnableMethodSecurity`). A new endpoint must get a rule in the same style as its siblings.
- Use stateless APIs (`SessionCreationPolicy.STATELESS`) with bearer or basic auth. Disable CSRF **only** when no cookie authenticates requests. Browser apps with session cookies keep CSRF on.
- CORS: list explicit origins. Never use `*` together with `allowCredentials(true)`. Configure it through `CorsConfigurationSource`.
- Error bodies for 401/403 should use the project's error format (`AuthenticationEntryPoint` and `AccessDeniedHandler`).

## JWT / OAuth2 resource server
- Use `spring-boot-starter-oauth2-resource-server` with `issuer-uri` or `jwk-set-uri`. Never decode a JWT by hand.
- Validate the issuer and expiry (the defaults), and add an **audience** validator. Map roles or scopes explicitly with `JwtAuthenticationConverter`, and do not trust arbitrary claims.
- HMAC keys come from the secret store, never from code or `application.yml` literals.

## Method security and object-level authorisation
- `@PreAuthorize("hasRole('ADMIN')")` for role checks. Ownership checks such as `@PreAuthorize("@bookAuth.canEdit(#id, authentication)")` or service-level checks prevent **IDOR**.
- `@PreAuthorize` on private methods, or a self-invocation inside the same bean, is **not enforced** (proxy-based).

## Passwords and users
- Use `PasswordEncoderFactories.createDelegatingPasswordEncoder()` or BCrypt or Argon2. Never `{noop}` outside tests, never MD5 or SHA-1, and no custom hashing.
- Never put a default or literal password in code or config. Tests generate their own credentials.

## Common misconfigurations (review checklist)
| Check | Severity if wrong |
|---|---|
| A new endpoint has no rule, or a different rule from siblings | blocker |
| `permitAll()` on a wildcard that covers admin paths | blocker |
| Actuator exposes more than `health`/`info` without auth | major |
| CSRF disabled while cookies authenticate | major |
| CORS `*` with credentials | major |
| Secrets in config with literal defaults | blocker |
| `@PreAuthorize` without `@EnableMethodSecurity` | blocker |
| The error dispatch is blocked by `denyAll()` | minor/major |

## Tests (with `java-testing`)
For every secured endpoint: anonymous → 401; wrong role → 403; right role → 2xx. Use `@WithMockUser(roles = …)` in web slice tests, or `jwt()` request post-processors for resource servers.
