# Software Factory: developer notes

Three Claude Code plugins in `plugins/`. Start with `docs/architecture.md`; decisions are in `docs/decisions.md`.

- **The core stays technology-neutral.** Anything about Java or Angular belongs in that profile's plugin.
- Shared workflow rules live only in the `workflow-protocol` skill. Do not repeat them in workflows or agents.
- Put what a workflow needs in skill bodies, not in supporting files (D8).
- Use only documented Claude Code features: `docs/claude-code-conventions.md`.
- Scripts are bash plus POSIX awk. No jq, yq or Python.
- `samples/` must stay green. Apply defects only through `samples/defect-fixtures/apply.sh`, on a copy.

## Checks
- `bash tests/core/run-tests.sh`: scripts and hooks, no Claude usage. Run after any script change; add `guard`, `gates`… to run one section; `AWK_POSIX=1` checks portability.
- `claude plugin validate plugins/<name>`
- `bash tests/validation/scenarios/<nn>-*.sh`: real sessions, uses your quota. `07` does not use Claude.
