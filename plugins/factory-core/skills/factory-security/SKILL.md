---
name: factory-security
description: Software Factory security review of an area or the whole project, read-only. Covers OWASP Top 10, authentication and authorisation, input validation, sensitive data handling, secrets, configuration and dependency vulnerabilities, using the scanners the project has configured. Reports findings without exposing secrets, and fixes only when explicitly asked.
argument-hint: "[area: path or concern, e.g. 'auth' or a source folder; default: whole project]"
disable-model-invocation: true
---

# /factory-security

Area: `$ARGUMENTS`, or the whole project if empty.

## Step 0 (always first, before any other tool call)
1. Read `.factory/config.yaml` at the project root: the git top level, otherwise the current directory.
   - **It does not exist:** reply exactly
     `No .factory/config.yaml found in <root>. Run /factory-onboard first to detect the stack and create it.`
     and stop. Make no other tool calls and create no files.
   - **It cannot be parsed:** quote the problem and stop.
2. Invoke the `workflow-protocol` skill (Skill tool). P1 (profiles), P2 (command `security`), P5, P6 and P8 apply. **No code changes** unless the user explicitly asks for fixes after the report. A fix then follows the `/factory-bugfix` stages from step 4 onwards.

## Stages

1. **Setup.** P1, P2.

2. **Scanners.** Run the gates `secret-scan` and the profile dependency-scan gates named in the profile routing (P6).
   - A dependency-scan gate that is `not_configured` is reported as a gap, with the profile's recommended scanner.
   - Never install a scanner without approval.

3. **Review** (agent `security-reviewer`). Load the `security-review` skill and the profile security skills from the profile routing. Scope: the area, or the whole project, prioritising entry points, authn/authz configuration, data access, file and HTTP clients, deserialisation, templates and rendering, and config files.

4. **Configuration review** (same agent): configuration files and profiles, CORS, headers, actuator and debug endpoints, logging of sensitive data, container and CI files (load the `cicd-docker-review` skill).

5. **Report** (P8).
   - Sort findings by severity, and include CWE or OWASP references where clear.
   - Evidence **never** contains secret values.
   - Section 8 lists what was not checked, such as runtime penetration testing or infrastructure.
   - End by offering: "Reply with the finding IDs to fix them via the bug-fix flow."
