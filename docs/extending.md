# Extending the factory

## Add a technology profile
Core files do not change: workflows look up `<name>-profile` for each entry in `profiles:`. The worked example is a **hypothetical** Python/FastAPI profile. It does not exist in this repository.

1. **Create the plugin.** Add `plugins/factory-python/.claude-plugin/plugin.json` (copy the Java one) and an entry in `.claude-plugin/marketplace.json`.
2. **Write the descriptor**, `skills/python-profile/SKILL.md`, with five sections:

   | Section | Python example |
   |---|---|
   | Detection | `pyproject.toml` or `requirements.txt` listing `fastapi`; path = that folder; versions from `requires-python` and the lockfile; ask if both Poetry and uv are present |
   | Gates | `python-test: { command: "cd <path> && uv run pytest", required: true }`; `python-lint` only if ruff is configured; `python-depscan: { command: null, required: false }` if there is no scanner |
   | Modules | `alembic` → skill `alembic-migrations`; or state that there are none |
   | Routing | engineer agent, skills per stage, test sources (`tests/**`), single-test command (`uv run pytest tests/x.py::test_y`), permission rules (`uv publish`), approval triggers |
   | Scaffold | `uv init`, where to read current versions, a health endpoint and its test. Leave it out if the profile is only for existing projects |

   Keep everything a workflow needs **in the skill body**. Separate files trigger a permission prompt (D8).
3. **Add one engineer agent**, `agents/python-engineer.md`. Copy `java-engineer.md`: same rules and tools, without `Agent`.
4. **Add only the skills you need**: project conventions and checklists, not general language knowledge. Reuse the core reviewers and `test-engineer`.
5. **Add a sample** in `samples/`, and an onboarding scenario: `01-onboard-java.sh <sample> python "java angular"`.
6. **Validate:** `claude plugin validate plugins/factory-python`, then onboarding, `07-gates-real.sh` and one feature run.

If a step seems to need a core change, the descriptor is missing something. Fix it there.

## Add a module to a profile
1. **Detection:** add the evidence that activates it.
2. **Modules:** map it to a skill or section, and say when to load it.
3. **Gates:** add gate lines, with `requires: [tool]` for tools that may be missing.
4. Write the skill or section, then re-run onboarding on a sample that uses it.

## Add a gate to one project
Edit `.factory/config.yaml`, then run `factory-gates --check .factory/config.yaml`. See [configuration.md](configuration.md).
