---
name: onboarding-rules
description: Factory rules for detecting a project's stack and proposing .factory/config.yaml and .claude/settings.json. Covers the inventory, profile detection, the config schema, the settings template and what to write after approval. Used by /factory-onboard and /factory-new.
user-invocable: false
---

# Onboarding rules

The calling workflow creates the run folder and holds the checkpoint. Before approval, write only to the run folder.

## Propose
1. **Technology-neutral inventory** (read-only; never open secret files):
   - Count files by extension. Use `git ls-files -co --exclude-standard`, or without git, skip obvious dependency and build-output folders.
   - List manifest and build files at depth ≤ 3.
   - CI: `.github/workflows/*`, `.gitlab-ci.yml`, `Jenkinsfile`, `azure-pipelines.yml`.
   - Containers and deploy: `Dockerfile*`, `docker-compose*.yml`, `compose*.yml`, `k8s/`, `helm/`, `*.tf`.
   - Existing `.claude/settings.json` and `CLAUDE.md`. The default branch from `git symbolic-ref refs/remotes/origin/HEAD`, else `main`.
2. **Profile detection.** Find every available skill named `<name>-profile`, invoke each one, and apply its **Detection** section to the inventory. Record evidence as `file:line`. Collect `paths`, `versions`, `modules`, gate lines (its **Gates** section) and formatters.
   - **Uncertain** (two build tools, several roots, an unreadable version): **ask**. Never guess.
   - Source files that no profile claims: report *"<language> files found; no factory profile installed"*. Never invent a profile.
   - A technology that has no module: report *"detected, not supported yet"*.
3. **Proposal.** Write `<RUN_DIR>/config.proposed.yaml`, using the schema below exactly, and validate it with `factory-gates --check <RUN_DIR>/config.proposed.yaml`; it must succeed. Write the merged settings to `<RUN_DIR>/settings.proposed.json`. `<RUN_DIR>/report.md` contains:
   - the inventory summary
   - detection evidence per profile
   - the proposed config
   - the settings merge, based on the template below:
     - `enabledPlugins`: `true` for `factory-core` and the detected profiles; `false` for every other `factory-*` plugin present in the session
     - permission rules from the template, plus each detected profile's **Permission rules**
     - every existing setting kept, and only missing entries added
   - optional, per machine (not committed): `.claude/settings.local.json` with `"permissions": {"additionalDirectories": ["<factory repo>/plugins"]}`, so that optional reference files inside factory skills can be read without a prompt
   - the `.gitignore` addition
   - open questions

## After approval
- Write the files and show `git diff --stat`.
- Claude Code asks for permission before editing its own `.claude/settings.json`, even in accept-edits mode. If that permission is denied, do not retry or work around it: tell the user to copy `<RUN_DIR>/settings.proposed.json` to `.claude/settings.json`.
- Append "Written" to `report.md`.
- Tell the user to start a new session (or run `/reload-plugins`) so the enabled and disabled plugins take effect.

## `.factory/config.yaml` schema (version 1)
`gates:` and `formatters:` use a **restricted YAML subset**: one entry per line, each a one-line flow mapping. Values are `"double-quoted"`, `'single-quoted'`, bare words, `true`, `false`, `null`, or `[a, b]`.
```yaml
version: 1
project: <name>
profiles: [<profile>, ...]           # each needs an available <profile>-profile skill
modules: [<module>, ...]             # only modules a profile defines
paths:                               # one key per profile; relative to root; trailing /
  <profile>: <path>/
versions:                            # detected; informational; never upgraded by the factory
  <name>: "<version>"
main_branch: main
gates:                               # run in this order, from the project root, with bash -c
  secret-scan: { command: "factory:secret-scan", required: true }
  <name>: { command: "<shell command>", required: true|false }
  <name>: { command: "...", required: false, requires: [<executable>] }   # missing exe → skipped
  <name>: { command: null, required: false }                              # → not_configured
  <name>: { manual: true }                                                # → manual_review
  <name>: { command: "...", skip: "<reason>" }                            # → skipped
formatters:                          # omit unless the project already has a formatter
  <name>: { match: "<glob on project-relative path>", command: "<cmd; {file} = edited file>" }
approvals:                           # true = stop and ask before such a change
  schema_changes: true
  new_dependencies: true
  public_api_changes: true
  security_sensitive: true
```
Gate keys: `command`, `required`, `requires`, `manual`, `skip`. Formatter keys: `match`, `command`. Gate names: `<profile>-<check>` or `secret-scan`. There are **no coverage thresholds** in this file: the project's own build enforces them.

## Settings template (merge into `.claude/settings.json`)
```json
{
  "extraKnownMarketplaces": { "software-factory": { "source": { "source": "directory", "path": "<absolute path of the factory repo>" } } },
  "enabledPlugins": { "factory-core@software-factory": true },
  "permissions": {
    "allow": ["Bash(factory-gates *)", "Bash(factory-secret-scan *)"],
    "deny": ["Read(.env)", "Read(.env.*)", "Read(**/*.pem)", "Read(**/*.key)", "Read(**/*.p12)", "Read(**/*.pfx)",
             "Read(**/*.jks)", "Read(**/*.keystore)", "Read(**/id_rsa*)", "Read(**/id_ed25519*)", "Read(**/credentials*)",
             "Read(**/secrets.*)", "Read(**/*.tfvars)", "Edit(.env)", "Edit(.env.*)", "Edit(**/*.pem)", "Edit(**/*.key)",
             "Edit(**/*.jks)", "Edit(**/*.keystore)"],
    "ask": ["Bash(git commit *)", "Bash(git push *)", "Bash(git merge *)", "Bash(git rebase *)", "Bash(git reset --hard *)",
            "Bash(git clean *)", "Bash(git branch -D *)", "Bash(gh pr create *)", "Bash(gh pr merge *)", "Bash(docker push *)",
            "Bash(kubectl *)", "Bash(helm *)", "Bash(terraform apply *)", "Bash(terraform destroy *)", "Bash(rm -rf *)", "Bash(rm -r *)"]
  }
}
```
For `extraKnownMarketplaces`: if the marketplace was added from a git URL instead, use the `github` or `git` source form. If you cannot determine the path, leave the entry out and say so.
