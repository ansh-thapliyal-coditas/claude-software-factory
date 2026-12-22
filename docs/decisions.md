# Decisions

Format: context → decision → consequence. Phase 1 decisions were approved on 2026-12-15.

## D1. Distribution: plugins in a local marketplace (accepted 2026-12-15)
- **Context:** The factory must install into many repos without copy-paste. The docs confirm that plugins can contain skills, agents and hooks, and that a local relative-path marketplace is read directly from its source directory. Plugins **cannot** ship permission rules.
- **Decision:** Three plugins (`factory-core`, `factory-java`, `factory-angular`) in a marketplace at the repo root. Profile activation per project goes through `enabledPlugins` in the target's `.claude/settings.json`, which `/factory-onboard` proposes and writes after approval, together with the permission rules.
- **Consequence:** There is no install script to maintain, and updates reach developers via `/reload-plugins` or a new session. Permission rules depend on a one-time approved settings write per project. Risk R1, user-scope versus project-scope enabling, is validated in Phase 2.

## D2. Workflows are skills, not `commands/` (accepted 2026-12-15)
- **Context:** The docs state that custom commands are merged into skills, and that skills add reference files.
- **Decision:** The nine workflows are skills with `disable-model-invocation: true`. They are invoked as `/factory-feature` (or `/factory-core:factory-feature`).
- **Consequence:** Workflows can carry reference files, and Claude cannot start a workflow on its own initiative.

## D3. Orchestration in the main session; agents cannot nest (accepted 2026-12-15)
- **Context:** The master prompt assumes subagents cannot spawn subagents. The current docs say they can, up to three levels deep. Subagents never get `AskUserQuestion`.
- **Decision:** Keep orchestration in workflow skills in the main session. Leave `Agent` out of every factory agent's `tools`.
- **Consequence:** The architecture is unchanged. Checkpoints can always reach the user, and delegation stays one level deep and auditable.

## D4. Gate runner and hooks in bash + awk, restricted YAML (accepted 2026-12-15)
- **Context:** The runner must be portable and must not assume Java or Node, since a profile might lack them. `jq`, `yq` and WSL are absent on this machine. Claude Code on Windows uses Git Bash for hooks, so bash is the one runtime every factory user already has.
- **Decision:** bash plus POSIX awk, no other dependencies. `config.yaml` gates use a one-line flow-mapping subset that the runner validates strictly. JSON (hook stdin, `gates.json`) is handled by a small, tested awk helper. Hooks **fail closed** for write targets they cannot parse.
- **Alternative:** Python 3 stdlib. Parsing would be more robust, but every developer machine would need Python 3.
- **Consequence:** There are no installs. The config format is stricter than full YAML, which is documented, and the runner reports the offending line.

## D5. Profile descriptor skill as the core ↔ profile contract (accepted 2026-12-15)
- **Context:** The core must contain no Java or Angular knowledge, yet onboarding must detect technologies and workflows must route to profile agents and gates.
- **Decision:** Each profile ships a `<profile>-profile` skill whose body has the sections Detection, Gates, Modules and Routing (amended by D8: originally four supporting files). Core workflows only iterate over `config.profiles` and invoke `<profile>-profile`.
- **Consequence:** A new technology means a new plugin with the same four sections and no core edits. This is the extension guide's worked example.

## D6. No coverage thresholds in factory config (accepted 2026-12-15)
- **Context:** The prompt says "no default thresholds; use what the project configures". Parsing JaCoCo or Istanbul reports would put technology logic in the core runner.
- **Decision:** Thresholds stay in the project's build configuration. The coverage gate just runs the project's check task.
- **Consequence:** The runner stays generic, and a project without a threshold gets a coverage gate that only reports.

## D7. Samples use build wrappers; Docker-dependent checks are skipped (accepted 2026-12-15)
- **Context:** No system Maven, Gradle or Docker is installed. JDK 21 and Node 24 / Angular CLI 21 are installed.
- **Decision:** `java-api` uses the Maven Wrapper and `fullstack` uses the Gradle Wrapper, so both build-tool modules are exercised. Testcontainers ITs are `disabledWithoutDocker`. Docker gates declare `requires: [docker]`.
- **Consequence:** The wrappers download Maven and Gradle into `~/.m2` and `~/.gradle`, which is outside the repo, and builds download dependencies there. Docker and PostgreSQL integration checks are reported `skipped` with the reason.

## D8. Workflow-critical content lives in skill bodies; scripts are reached through plugin `bin/` (2026-12-15, made during Phase 2 validation)
- **Context:** Headless validation showed that Read calls on plugin files outside the project directory are permission-checked. `claude -p` auto-denies them, and interactive users get a prompt on first use. Workflows that began with "read `${CLAUDE_PLUGIN_ROOT}/reference/workflow-protocol.md`" stopped there, and one skipped the missing-config check. A skill body is loaded by the Skill tool without a file Read.
- **Decision:**
  1. The protocol and result format are in the `workflow-protocol` skill; the report template in `reporting`; the config schema and settings template in `onboarding-rules` (moved out of `factory-onboard` by D9).
  2. Profile descriptors are single skill bodies.
  3. `factory-gates` and `factory-secret-scan` are plugin `bin/` executables (documented: `bin/` is added to the Bash PATH).
  4. Every workflow does its config check inline first.
  5. Supporting files remain only for optional detail.
- **Consequence:**
  - Workflows run without extra permissions.
  - Skill bodies are a little longer, but `workflow-protocol` loads once per run.
  - The optional `additionalDirectories` setting in `.claude/settings.local.json` lets users skip the prompt for supporting files. Onboarding proposes it per machine, and it is not committed.
  - This is not a §19 architecture change: the layers, the contract and the distribution are unchanged.

## D9. New projects: one workflow, documents in the repository
- **Context:** The factory could only work on code that already existed.
- **Decision:**
  1. `/factory-new` handles both a new project and changed requirements. There is no separate "change" command.
  2. The spec, design and backlog are Markdown files in the project's `docs/`, under version control. No database, no tracker integration.
  3. Technology details are in an optional **Scaffold** section of each profile. Versions come from the official generators at run time, so they do not go stale here.
  4. Rules that `/factory-onboard` and `/factory-new` share moved to the `onboarding-rules` skill, because a workflow you start by hand cannot be called by another one.
  5. `factory-gates --config <file>` runs the gates of a proposed config, so the skeleton is proven before that config is approved.
- **Consequence:** No new agents. A profile without a Scaffold section still works for existing projects.
