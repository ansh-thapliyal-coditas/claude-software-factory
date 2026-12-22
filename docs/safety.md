# Safety

The factory is not an autonomous coding system. Three layers apply, from strongest to weakest.

## 1. Permission rules (Claude Code enforces them)
`/factory-onboard` proposes these for `.claude/settings.json`. Plugins cannot ship them, so **they apply only after the file is written**.

| Rule | Covers |
|---|---|
| **deny** | reading or editing `.env*`, private keys, keystores, `credentials*`, `secrets.*`, `*.tfvars` |
| **ask** | `git commit`, `push`, `merge`, `rebase`, `reset --hard`, `clean`, `branch -D`; `gh pr create` / `merge`; `docker push`; `kubectl`; `helm`; `terraform apply` / `destroy`; `rm -r`; each profile's publish, deploy and install commands |
| **allow** | `factory-gates`, `factory-secret-scan` |

## 2. Hooks (active whenever `factory-core` is enabled)
**`guard.sh`** runs before Read, Write, Edit, NotebookEdit, Bash and PowerShell calls. It blocks with exit code 2, and it also blocks when it cannot parse its input.

| Blocks | Still allowed |
|---|---|
| reading, writing or naming a secret file in a command | `.env.example`, `.sample`, `.template`, `*.pub` |
| writes outside the project root | temp folders and `~/.claude`; reads elsewhere |
| `rm` on a root, home, current or parent directory; recursive deletes outside the project | `rm -rf target` inside the project |
| `git push` with `--force`, `-f`, `--delete`, `--mirror` or `+ref` | a normal push (the **ask** rule covers it) |
| `mkfs`, `dd of=/dev/…`, `shred`, drive format, fork bombs, recursive `chmod`/`chown` on `/` or home | |
| `DROP` / `TRUNCATE` typed in a shell command | the same statements inside migration files |

`FACTORY_GUARD_ALLOW_DIRS` (separated by `|`) replaces the list of writable folders outside the project.

**`format.sh`** runs after an edit, and only if the config has a `formatters:` entry matching the file.

## 3. Workflow checkpoints (instructions to Claude)
A workflow ends its turn with *"Reply `approve` to continue…"* and continues only on explicit approval.

| Workflow | Stops |
|---|---|
| onboard | before writing any config |
| feature | after the plan (A); before it is declared done (B) |
| bugfix | after the root cause and proposed fix |
| refactor | after the proposal |

`approvals:` in the config adds stops for schema, dependency, public API and security-sensitive changes. The factory never commits, pushes or merges by itself. Uncommitted work is listed, and you are asked before anything continues.

## Secrets in reports
Gate commands, output and logs are redacted before they are written. Each run folder is scanned with `factory-secret-scan` before its report is final. The scanner prints the file, line and rule, never the value. Put `factory:allow-secret` on a line to accept a known false positive.

## Limits
- The shell guard matches **command text**. A script, an alias, a variable or an encoded command can get past it. Rely on permission rules and your own review.
- "Test files only" and "read-only reviewer" are instructions, because an agent with Bash can write files. The main session checks `git status` after each agent that may edit.
- The scanner uses patterns. It can miss secrets and flag harmless text.

## Windows
Hooks run in the Git Bash that Claude Code uses. Short paths (`ANSH~1.THA`), `/c/…` and `C:\…` are treated as the same location. The guard adds about 0.6 s to each guarded call. Claude Code itself asks before writing to a short (`~1`) path.
