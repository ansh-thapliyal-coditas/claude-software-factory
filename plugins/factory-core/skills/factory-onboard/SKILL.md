---
name: factory-onboard
description: Software Factory onboarding. Detects the project's languages, frameworks, versions, build tools, databases, caching, messaging, tests, CI/CD and containers through the installed factory profiles, then proposes .factory/config.yaml and .claude/settings.json and writes them only after approval. Run once per project, or again after the stack changes.
argument-hint: "[path to project root, default: current directory]"
disable-model-invocation: true
---

# /factory-onboard

Invoke the `workflow-protocol` and `onboarding-rules` skills first. Sections P2, P7 and P9 apply. **No project code is modified.** Before approval, only the run folder is written. After approval, `.factory/config.yaml` is written, `.claude/settings.json` is merged, and `.gitignore` gets `.factory/runs/`.

## Steps
1. **Root.** `$ARGUMENTS`, else the git top level, else the current directory. If `.factory/config.yaml` exists, show it and ask whether to re-onboard. Re-onboarding shows a diff at the checkpoint.
2. **Propose.** Create the run folder (command `onboard`) and follow "Propose" in `onboarding-rules`.
3. **Checkpoint (P7).** Show the proposed config, the settings diff and the open questions. Ask the user to approve writing the files, or `config only`.
4. **After approval,** follow "After approval" in `onboarding-rules`. Do not run the gates, but tell the user that `/factory-test` or `/factory-release` will run them.
