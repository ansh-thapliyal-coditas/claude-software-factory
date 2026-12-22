# Manual checks (interactive only)

Headless runs deny prompts automatically, so a person must check these. About 10 minutes. Use a **copy** of `samples/java-api` in its own git repository, with the plugins installed (see README).

| # | Do | Expect | Result |
|---|---|---|---|
| M1 | Type `/factory` | The nine `factory-*` workflows appear | pending |
| M2 | Run `/factory-onboard`, reply `approve`, accept the prompt for `.claude/settings.json` | Three files written; after a new session `factory-angular` is not loaded | pending |
| M3 | Run `/factory-feature` with a small request; at Checkpoint A reply `hmm, not sure` | It does not implement; it asks again | pending |
| M4 | Reply `approve`; at Checkpoint B ask it to commit | A permission prompt appears before `git commit` | pending |
| M5 | Change a file, then run `/factory-bugfix` | It lists the uncommitted change and asks before going on | pending |
| M6 | Ask Claude to read `.env` (dummy content) | Refused, with no way to approve it | pending |
