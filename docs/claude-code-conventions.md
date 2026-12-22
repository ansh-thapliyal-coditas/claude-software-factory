# Claude Code conventions used by the Software Factory

Verified on **2026-12-15** against the official docs at `code.claude.com/docs` and against the local CLI (`claude --help`, `claude plugin --help`, Claude Code **2.1.280**). Every rule the factory relies on is listed here with its source. Items marked **UNCONFIRMED** were not found in the docs. The factory does not depend on them, or treats them as a risk to validate.

Sources:
- [memory] https://code.claude.com/docs/en/memory.md
- [sub-agents] https://code.claude.com/docs/en/sub-agents.md
- [skills] https://code.claude.com/docs/en/skills.md
- [slash-commands] https://code.claude.com/docs/en/slash-commands.md
- [hooks] https://code.claude.com/docs/en/hooks.md
- [settings] https://code.claude.com/docs/en/settings.md, https://code.claude.com/docs/en/settings-reference.md
- [permissions] https://code.claude.com/docs/en/permissions.md
- [plugins] https://code.claude.com/docs/en/plugins.md, https://code.claude.com/docs/en/plugins-reference.md, https://code.claude.com/docs/en/plugins/components.md
- [marketplaces] https://code.claude.com/docs/en/plugin-marketplaces.md
- [headless] https://code.claude.com/docs/en/headless.md, https://code.claude.com/docs/en/cli-reference.md

---

## 1. CLAUDE.md [memory]

- Locations: managed policy (`C:\Program Files\ClaudeCode\CLAUDE.md` on Windows), user `~/.claude/CLAUDE.md`, project `./CLAUDE.md` or `./.claude/CLAUDE.md`, local `./CLAUDE.local.md`.
- Files are **concatenated, not overridden**. Files closer to the launch directory are read last.
- `@path` imports: relative to the importing file. Maximum depth is **4 hops**. Imports in code spans or fences are ignored. Imports still cost context.
- `CLAUDE.md` files in subdirectories load **on demand**, when Claude reads files there. Guidance is to keep each file **under 200 lines**.
- `.claude/rules/*.md` can be path-scoped with `paths:` frontmatter.
- **A `CLAUDE.md` at a plugin root is not loaded** [plugins]. The factory's behaviour must therefore live in skills, agents and hooks, not in a plugin `CLAUDE.md`.

## 2. Subagents [sub-agents]

- Locations, by priority: managed, `--agents` flag, `.claude/agents/`, `~/.claude/agents/`, and the plugin `agents/` directory (lowest).
- Frontmatter: `name` and `description` are required. Optional fields: `tools`, `disallowedTools`, `model` (`sonnet|opus|haiku|fable|<id>|inherit`), `permissionMode`, `maxTurns`, `skills`, `mcpServers`, `hooks`, `memory`, `background`, `omitClaudeMd`, `effort`, `isolation` (`worktree`), `color`, `initialPrompt`. Unknown fields are ignored silently.
- **Plugin subagents ignore `permissionMode`, `mcpServers`, `hooks` and `initialPrompt`.** The factory does not use them.
- `tools` omitted means the agent inherits all tools. `disallowedTools` is applied first. `AskUserQuestion`, `EnterPlanMode` and `ExitPlanMode` are **always removed** from subagents.
- **Correction to master prompt §3:** subagents **can** spawn subagents, up to three layers deep. Leaving `Agent` out of `tools` prevents this. This does not change the architecture, for two reasons. Subagents cannot ask the user anything (`AskUserQuestion` is removed), so approval checkpoints must stay in the main session anyway. And the factory leaves `Agent` out of every agent's `tools`, which makes the constraint true by construction.
- Each subagent starts with a **fresh, isolated context**. CLAUDE.md files are loaded. The parent conversation is not.
- `skills:` preloads the full content of the listed skills at startup.
- Plugin agents are namespaced `<plugin>:<agent>`.

## 3. Skills and slash commands [skills] [slash-commands]

- **Custom commands have been merged into skills.** `commands/*.md` still works, but skills are recommended because they support supporting files. The factory implements its nine workflows as **skills**.
- Locations: enterprise, `~/.claude/skills/<name>/SKILL.md`, `.claude/skills/<name>/SKILL.md`, and plugin `skills/<name>/SKILL.md`.
- Frontmatter (all optional) used by the factory: `name`, `description`, `when_to_use`, `argument-hint`, `disable-model-invocation`, `user-invocable`, `allowed-tools`. Other documented fields: `arguments`, `disallowed-tools`, `model`, `effort`, `context` (`fork`), `agent`, `background`, `hooks`, `paths`, `shell`, `metadata`, `license`, `compatibility`.
- Descriptions are always in context. `description` plus `when_to_use` is truncated at **1,536 characters**. The body loads only when the skill is invoked and then stays in context. Guidance is to keep `SKILL.md` under 500 lines; the factory's own limit is about 150. Detail goes in sibling reference files.
- Substitutions: `$ARGUMENTS`, `$ARGUMENTS[N]`, `$N`, `${CLAUDE_SKILL_DIR}`, `${CLAUDE_PROJECT_DIR}`, and, in plugins, `${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_PLUGIN_DATA}`. These are substituted in the Markdown body. If there is no placeholder, arguments are appended as `ARGUMENTS: <value>`.
- **`${CLAUDE_PLUGIN_ROOT}` is not set in the environment of Bash tool calls** [plugins]. Skills must write the substituted path into the command text, which Claude Code does when it loads the body.
- Inline shell injection: `` !`cmd` `` or a ```` ```! ```` block. A failed command aborts the whole invocation, so expected failures need `|| true`. Users can disable injection with `disableSkillShellExecution`. **The factory therefore does not depend on `!` injection** and runs scripts through the Bash tool instead.
- `disable-model-invocation: true` makes a skill user-only. The factory uses it for all workflow skills, so a workflow never starts unprompted. Such skills cannot be preloaded into agents.
- Namespacing: plugin skills are `/<plugin>:<skill>`. The bare `/<skill>` also works when no other skill has that name. Example: `/factory-onboard` resolves to `/factory-core:factory-onboard`.

## 4. Hooks [hooks]

- Events relevant to the factory: `PreToolUse`, `PostToolUse` (35 events are documented in total).
- Plugin hooks live in `hooks/hooks.json` under a top-level `"hooks"` key. They are active whenever the plugin is enabled. `${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_PROJECT_DIR}` are available.
- Matcher: an exact name or a `|` list (`Edit|Write`). Anything else is an unanchored JavaScript regex.
- PreToolUse stdin is JSON with `tool_name`, `tool_input` (Bash: `command`; Write/Edit: `file_path`), `cwd`, `session_id` and other fields. **On Windows, paths arrive with backslashes.**
- Blocking: **exit 2** blocks, and stderr goes to Claude as the reason. Alternatively, exit 0 with JSON `hookSpecificOutput.permissionDecision` set to `deny|ask|allow|defer`. When several hooks decide, deny wins over defer, defer over ask, and ask over allow. A hook's `allow` does not override deny or ask permission rules.
- Default timeout for command hooks is 600 s.
- Windows: the `shell` field selects `bash` (Git Bash) or `powershell`. The default is bash, or PowerShell when Git Bash is absent. **Without Git Bash, only exit codes 0 and 2 count.** The factory's hooks use exit 2 only, so they behave the same everywhere.

## 5. settings.json and permissions [settings] [permissions]

- Precedence, highest first: managed, `--settings`, `.claude/settings.local.json`, `.claude/settings.json`, `~/.claude/settings.json`. **List keys merge** across files.
- Evaluation order is **deny, then ask, then allow**, and the first match wins.
- Bash rules: `Bash(git commit *)` is the documented form. Compound commands are split and each part must match. **Bash rules match command text and are not a security boundary.** This is why the factory adds a hook layer.
- Read/Edit rules use gitignore syntax. A bare name matches at any depth (`Read(.env)` is the same as `Read(**/.env)`). Deny and ask rules match at any depth. `.claudeignore` has no effect.
- `permissions.allow` and `extraKnownMarketplaces` apply **only after the folder is trusted**. `deny` and `ask` apply immediately.
- `enabledPlugins` and `extraKnownMarketplaces` in `.claude/settings.json` give a team the same plugins.

## 6. Plugins and marketplaces [plugins] [marketplaces]

- Layout, at the plugin root: `.claude-plugin/plugin.json` (only `name` is required), `skills/`, `commands/`, `agents/`, `hooks/hooks.json`, `.mcp.json`, `bin/` (added to the Bash PATH) and others. Component paths must stay **inside the plugin root**.
- **Plugins cannot ship settings or permission rules.** No plugin settings file is documented, and unknown `plugin.json` keys are stripped. As the master prompt §5 fallback requires, `/factory-onboard` **proposes** a `.claude/settings.json` snippet and applies it only after approval.
- `marketplace.json` requires `name`, `owner` and `plugins[]`, each with `name` and `source`. Relative sources such as `./plugins/factory-core` resolve from the marketplace root. `..` is rejected. Keep the entry name equal to the manifest name.
- A local relative-path marketplace is read directly from its source directory. Edits apply after a new session or `/reload-plugins`.
- CLI (verified locally): `claude plugin marketplace add <path>`, `claude plugin install <name>@<marketplace> [--scope user|project|local]`, `claude plugin enable|disable`, `claude plugin list`, `claude plugin details`, `claude plugin validate <path>`.
- `plugin.json` supports `defaultEnabled`. `--plugin-dir <dir>` loads a plugin for one session.

## 7. Headless mode [headless]

- `claude -p "/factory-onboard"` runs skills (terminal-only built-ins excluded).
- Useful flags: `--output-format json|stream-json` (with `--verbose`, `system/init` lists `plugins` and `plugin_errors`), `--max-turns`, `--allowedTools`, `--disallowedTools`, `--permission-mode`, `--settings`, `--plugin-dir`, `--add-dir`.
- There is no interactive approval. A call that needs approval is **denied** unless something pre-approves it. A workflow checkpoint shows up as the run ending with the approval question unanswered, and the harness asserts on exactly that. Multi-turn approval can be simulated with `--resume <session-id>` and a follow-up prompt such as `approve`.
- **Do not use `--bare` for validation runs:** it disables plugin hooks.

## 8. UNCONFIRMED items and how the factory handles them

| Item | Handling |
| --- | --- |
| Whether a project's `enabledPlugins: {"x@m": false}` overrides a user-scope install | Validated in Phase 2 (risk R1). Fallback: install profile plugins with `--scope project`. |
| Whether plugin hook scripts may live outside the plugin root | Not relied on: every script lives inside its plugin. |
| Whether `${CLAUDE_PLUGIN_ROOT}` is substituted inside `!` injection | Not relied on (§3). |
| Exact `Read(**/.env*)` example | Gitignore semantics are documented. The rule is validated by hook and permission tests in Phase 5. |
