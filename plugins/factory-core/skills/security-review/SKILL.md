---
name: security-review
description: Factory security-review method. Covers OWASP Top 10 triage, untrusted-input tracing, authorisation checks, secrets detection, configuration review and how to report findings without exposing secrets. Profile security skills add framework specifics. Use for any security review (security-reviewer agent, /factory-security, /factory-review, /factory-feature stage 9).
---

# Security review

## Method
1. **Entry points:** list HTTP handlers, message listeners, scheduled jobs that read external data, file uploads, and UI routes and forms.
2. **Trace untrusted input to sinks.** For each sink, check that validation or encoding is applied *at the sink's context*.
   | Sink | Risk | Expect |
   |---|---|---|
   | SQL / JPQL / query builders | injection (CWE-89) | parameter binding, never string concatenation |
   | HTML / DOM | XSS (CWE-79) | framework auto-escaping, no raw HTML sinks with user data |
   | Shell / process | command injection (CWE-78) | no shell, argument arrays, allow-lists |
   | File paths | path traversal (CWE-22) | normalise and confine to a base directory |
   | URLs fetched server-side | SSRF (CWE-918) | allow-list hosts |
   | Redirects | open redirect (CWE-601) | relative or allow-listed targets |
   | Deserialisation | RCE (CWE-502) | no polymorphic or native deserialisation of untrusted data |
   | Logs | log injection or data leakage (CWE-117/532) | no secrets or personal data; sanitise newlines |
3. **Authorisation:** every endpoint and route has an explicit rule. Object-level checks exist where IDs come from the client (IDOR, CWE-639). Compare with sibling endpoints: a missing rule where siblings have one is a **blocker**.
4. **Authentication and session:** token validation (signature, expiry, audience), password storage (adaptive hash), CSRF where cookies authenticate, and token storage on the client.
5. **Secrets and configuration:** no credentials in code, config or tests (run the secret scanner); debug and management endpoints are restricted; CORS is not `*` with credentials; security headers are present; errors do not leak stack traces.
6. **Dependencies:** review the scanner output. Report each vulnerable package with its version, advisory ID and fixed version. A bump of a framework major version is its own task.

## Reporting rules
- Severity follows exploitability and impact: a remotely exploitable, unauthenticated issue or a data exposure is a **blocker**.
- Evidence is `file:line` plus a code quote that **does not include secret values**. Write `[REDACTED]` for them.
- Never "suppress" a finding without evidence that it is not exploitable. Record the reasoning.
- `Not checked` must list what static review cannot cover: runtime configuration, infrastructure, third parties.

## OWASP Top 10 quick map
A01 access control · A02 crypto failures · A03 injection · A04 insecure design · A05 misconfiguration · A06 vulnerable components · A07 auth failures · A08 integrity (deserialisation, CI) · A09 logging and monitoring · A10 SSRF.
