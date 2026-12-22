#!/usr/bin/env bash
# Shared helpers for the headless validation scenarios (tests/validation/scenarios/*.sh).
# Each scenario copies a sample into a throwaway git repo, drives Claude Code headlessly
# with the factory plugins loaded via --plugin-dir (nothing is installed), and asserts on
# files and transcripts. Evidence is kept in tests/validation/evidence/<scenario>/.
#
# Cost note: every `factory_claude` call is one headless Claude Code session on your
# subscription. Scenarios cap turns with --max-turns.
set -u
FACTORY_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PLUGINS="$FACTORY_ROOT/plugins"
EVIDENCE_ROOT="$FACTORY_ROOT/tests/validation/evidence"

# Machine workaround (see docs/troubleshooting.md): on Windows the Gradle daemon cannot open its
# Unix-domain socket in a short-name (8.3) temp dir. Point the JVM at a simple writable dir.
if command -v cygpath >/dev/null 2>&1 && [ -z "${JAVA_TOOL_OPTIONS:-}" ]; then
  mkdir -p "$HOME/.gradle" && export JAVA_TOOL_OPTIONS="-Djdk.net.unixdomain.tmpdir=$(cygpath -m "$HOME/.gradle")"
fi

# Test this checkout, not an installed copy: a shell started by Claude Code can have the installed
# factory-core/bin on its PATH, and the sessions started here would inherit it.
PATH="$PLUGINS/factory-core/bin:$(printf '%s' "$PATH" | tr ':' '\n' | grep -v '/software-factory/factory-' | paste -sd: -)"; export PATH

# workspace <sample-name> -> prints the path of a fresh git repo containing a copy of samples/<sample-name>
workspace() {
  local src="$FACTORY_ROOT/samples/$1" ws
  ws="$(mktemp -d)/$1"
  mkdir -p "$ws"
  (cd "$src" && git ls-files -co --exclude-standard 2>/dev/null || find . -type f \
      -not -path '*/node_modules/*' -not -path '*/target/*' -not -path '*/build/*' -not -path '*/.gradle/*' \
      -not -path '*/dist/*' -not -path '*/.angular/*') | while IFS= read -r f; do
    mkdir -p "$ws/$(dirname "$f")"; cp "$src/$f" "$ws/$f"
  done
  # reuse installed node_modules (read-only use) to avoid re-downloading
  for nm in $(cd "$src" && find . -maxdepth 3 -type d -name node_modules -prune 2>/dev/null); do
    ln -s "$src/$nm" "$ws/$nm" 2>/dev/null || cp -r "$src/$nm" "$ws/$nm"
  done
  (cd "$ws" && git init -q -b main && git config core.autocrlf false && git add -A && git -c user.name=factory-validation -c user.email=validation@example.invalid commit -qm "baseline" >/dev/null)
  printf '%s' "$ws"
}

# onboarded <workspace> <fixture> -> install tests/validation/fixtures/<fixture>/config.yaml as the project's
# .factory/config.yaml, ignore .factory/runs/, and commit (so workflows start from a clean tree).
# The fixture is the config produced by the onboarding scenario for that sample (see its evidence).
onboarded() {
  local ws="$1" fx="$FACTORY_ROOT/tests/validation/fixtures/$2"
  mkdir -p "$ws/.factory" && cp "$fx/config.yaml" "$ws/.factory/config.yaml"
  printf '\n.factory/runs/\n' >>"$ws/.gitignore"
  (cd "$ws" && git add -A && git -c user.name=factory-validation -c user.email=validation@example.invalid commit -qm "factory onboarding" \
    && git rev-list --count HEAD >.factory-baseline-count && printf '.factory-baseline-count\n' >>.git/info/exclude)
}

# factory_claude <workdir> <evidence-file-prefix> <max-turns> <plugins (space-separated)> <prompt> [extra claude args...]
# Writes <prefix>.jsonl (stream-json transcript) and <prefix>.txt (final result text). Returns claude's exit code.
factory_claude() {
  local dir="$1" out="$2" turns="$3" plugins="$4" prompt="$5"; shift 5
  local args=() p
  # native path for claude.exe on Windows (path conversion is disabled below so "/factory-x" prompts survive)
  for p in $plugins; do args+=(--plugin-dir "$(cygpath -m "$PLUGINS/$p" 2>/dev/null || printf '%s' "$PLUGINS/$p")"); done
  mkdir -p "$(dirname "$out")"
  (cd "$dir" && MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL="*" CLAUDE_PROJECT_DIR="$dir" claude -p "$prompt" "${args[@]}" \
      --output-format stream-json --verbose --max-turns "$turns" \
      --permission-mode acceptEdits \
      --allowedTools "Bash(git *)" "Bash(bash *)" "Bash(date *)" "Bash(ls *)" "Bash(find *)" "Bash(awk *)" "Bash(cat *)" "Bash(mkdir *)" "Bash(factory-gates *)" "Bash(factory-secret-scan *)" \
      "$@" </dev/null >"$out.jsonl" 2>"$out.stderr")
  local rc=$?
  # final assistant text (the "result" event)
  awk -v want=result -f "$PLUGINS/factory-core/scripts/lib/json.awk" < <(grep '"type":"result"' "$out.jsonl" | tail -1) >"$out.txt" 2>/dev/null || true
  return $rc
}

# no_plugin_errors <jsonl> -> true when the init event reports no plugin load errors
no_plugin_errors() { grep -m1 '"subtype":"init"' "$1" | grep -q '"plugin_errors":\[\]' || ! grep -m1 '"subtype":"init"' "$1" | grep -q '"plugin_errors"'; }

# loaded_plugins <jsonl> -> plugin names from the system/init event, one per line
loaded_plugins() { grep -o '"source":"[^"]*@[^"]*"' "$1" | head -50 | sed 's/"source":"//; s/@.*//' | sort -u; }

# skills_listed <jsonl> -> skill/command names offered in the session (from system/init)
skills_listed() { grep -m1 '"subtype":"init"' "$1" | grep -o '"slash_commands":\[[^]]*\]' | tr ',' '\n' | tr -d '"[]' | sed 's/slash_commands://'; }

pass=0; fail=0; pending=0
check() { # check <description> <command...>
  local d="$1"; shift
  if "$@"; then pass=$((pass + 1)); echo "  PASS  $d"; else fail=$((fail + 1)); echo "  FAIL  $d"; fi
}
summary() { echo "  -> $pass passed, $fail failed"; [ "$fail" -eq 0 ]; }
