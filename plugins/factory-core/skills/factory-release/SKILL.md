---
name: factory-release
description: Software Factory release-readiness assessment, read-only. Runs every configured quality gate and reviews unreleased changes for security, configuration, database migrations, deployment artefacts, documentation and known risks. Produces a go / no-go recommendation with evidence. Never tags, deploys or pushes.
argument-hint: "[range or tag to compare against, default: last tag (git describe --tags --abbrev=0) or main_branch]"
disable-model-invocation: true
---

# /factory-release

## Step 0 (always first, before any other tool call)
1. Read `.factory/config.yaml` at the project root: the git top level, otherwise the current directory.
   - **It does not exist:** reply exactly
     `No .factory/config.yaml found in <root>. Run /factory-onboard first to detect the stack and create it.`
     and stop. Make no other tool calls and create no files.
   - **It cannot be parsed:** quote the problem and stop.
2. Invoke the `workflow-protocol` skill (Skill tool). P1 (profiles), P2 (command `release`), P5, P6 and P8 apply. **Read-only:** no code changes, tags, deploys or pushes.

## Stages

1. **Scope.**
   - The base is `$ARGUMENTS`, or `git describe --tags --abbrev=0`, or `<main_branch>`.
   - Record `git log --oneline <base>..HEAD` and `git diff --stat <base>..HEAD`.
   - Uncommitted changes count as **not releasable**: list them.

2. **All gates** (P6), without exceptions. Any required gate that is not `passed` is a no-go item, unless the user has explicitly waived it.

3. **Security** (agent `security-reviewer`) on the `<base>..HEAD` diff, plus the dependency-scan gate results.

4. **Release checks** (main session, using the `cicd-docker-review` skill and the profile routing (release stage)):
   - **Migrations:** present, ordered, reversible or with a documented rollback, and backward-compatible with the previous app version.
   - **Configuration:** new properties have defaults or are documented; no secrets in config; environment-specific values are externalised.
   - **Deployment:** the container or CI files changed consistently, health checks are present, and versions are bumped where the project does so.
   - **Docs:** the changelog or README is updated for user-visible changes, if the project keeps them.
   - **Known risks:** open findings from earlier runs in `.factory/runs/*/report.md` since `<base>`.

5. **Requirements** (only if `docs/spec.md` and `docs/backlog.md` exist). One row per requirement and non-functional need that is not `removed`: ID, features, result, evidence.
   - **built and tested:** every feature that names it is `done`, the tests listed there exist, and the gate that runs them passed in stage 2
   - **built, not tested:** the features are `done`, but a listed test is missing or its gate did not pass
   - **not built:** a feature is not `done`, or no feature names it. Show open questions here too.

   Check the test files; do not trust the backlog alone. If anything is not built or not tested, the best possible result is GO WITH RISKS.

6. **Report** (P8) with a checklist table in section 8: item, status (ok / issue / n/a), evidence. The summary ends with **GO**, **GO WITH RISKS** or **NO-GO**, and the reasons. The human decides.
