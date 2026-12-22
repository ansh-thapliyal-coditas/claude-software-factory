# Troubleshooting

| Symptom | Cause and fix |
|---|---|
| `No .factory/config.yaml found…` | Run `/factory-onboard` in that project. |
| `Profile 'x' is configured but plugin factory-x is not enabled` | Set `"factory-x@software-factory": true` in `.claude/settings.json`, then start a new session. |
| Onboarding did not write `.claude/settings.json` | Claude Code protects that file and the write was declined. Copy `settings.proposed.json` from the run folder. |
| Enabled or disabled plugins did not change | Start a new session or run `/reload-plugins`. |
| `config.yaml:<line>: …`, exit code 3 | `gates:` and `formatters:` need one `{ … }` entry per line. Check with `factory-gates --check <file>`. |
| A gate is `skipped` | Read `reason` in `gates.json`: usually a missing tool from `requires:` (such as docker) or a `skip:` entry. |
| Overall result is `incomplete` (exit 2) | A required gate was skipped or is not configured. |
| `Software Factory guard blocked this action` | See [safety.md](safety.md). Do secret-file work yourself. For another writable folder, set `FACTORY_GUARD_ALLOW_DIRS`. |
| The secret scan flags a harmless line | Add `factory:allow-secret` in a comment on that line. |
| Prompt to read a file inside a factory plugin | Optional reference file. Allow it, or add the plugins folder to `additionalDirectories` in `.claude/settings.local.json`. |
| Gates stop after 10 minutes | That is the Bash tool's limit. Run slow gates by name, or run them in CI and mark them `skip: "runs in CI"`. |

## Windows
| Symptom | Cause and fix |
|---|---|
| Gradle: `Unable to establish loopback connection` | The JVM cannot open a socket in a short-name temp folder. Set `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=C:/Users/<you>/.gradle` on that machine. |
| `claude -p "/factory-…"` from Git Bash runs something else | Git Bash rewrites `/factory-x` into a file path. Set `MSYS_NO_PATHCONV=1`, and pass `--plugin-dir` as `C:/…`. |
| Hooks fail with `bash: command not found` | Install Git for Windows. |

## Headless use (`claude -p`)
Prompts are denied automatically, so pass `--allowedTools` for your build commands. Continue after a checkpoint with `claude -p "approve" --resume <session-id>`. See `tests/validation/lib.sh` for a working call.
