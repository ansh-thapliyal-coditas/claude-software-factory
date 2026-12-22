---
name: factory-performance
description: Software Factory performance review of an area, read-only and evidence first. Covers API latency paths, database queries and N+1, caching, memory and CPU, concurrency, and frontend rendering and bundle size. Every finding needs code or measurement evidence. Fixes only when explicitly asked.
argument-hint: "[area: endpoint, path or concern; default: whole project]"
disable-model-invocation: true
---

# /factory-performance

Area: `$ARGUMENTS`, or the whole project if empty.

## Step 0 (always first, before any other tool call)
1. Read `.factory/config.yaml` at the project root: the git top level, otherwise the current directory.
   - **It does not exist:** reply exactly
     `No .factory/config.yaml found in <root>. Run /factory-onboard first to detect the stack and create it.`
     and stop. Make no other tool calls and create no files.
   - **It cannot be parsed:** quote the problem and stop.
2. Invoke the `workflow-protocol` skill (Skill tool). P1 (profiles), P2 (command `performance`), P5, P6 and P8 apply. **No code changes** unless the user explicitly asks after the report. A fix then follows `/factory-bugfix` from step 4, plus a before/after measurement.

## Stages

1. **Setup.** P1, P2.

2. **Review** (agent `performance-reviewer`). Load the `performance-analysis` skill and the profile performance skills from the profile routing. Brief it with the area and these required outputs:
   - hot paths identified
   - findings with evidence, which is one of: a code pattern with `file:line` (for example a query in a loop), a measurement command plus its output, or an existing test or benchmark result
   - for each finding, how to measure the improvement

3. **Measurements.** Allowed only when they are cheap and safe locally: an existing benchmark, a test with SQL logging, a build bundle-size report. Run them through Bash and quote the command and exit code. Never run load tests against shared environments.

4. **Report** (P8).
   - Label each finding **measured** or **inferred from code**.
   - End by offering fixes for chosen finding IDs.
