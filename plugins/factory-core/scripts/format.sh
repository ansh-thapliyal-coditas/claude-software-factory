#!/usr/bin/env bash
# format.sh: optional PostToolUse formatter hook for the Software Factory.
#
# Does nothing (exit 0) unless the project's .factory/config.yaml has a `formatters:` block:
#
#   formatters:
#     web: { match: "web/*", command: "<project formatter> {file}" }
#     api: { match: "api/*", command: "<project-wide format task>" }
#
# `match` is a shell glob against the project-relative path of the edited file ('*' also
# matches '/'). `{file}` in `command` is replaced by that relative path (shell-quoted).
# Only the first matching formatter runs. Formatter failures never block the edit
# (exit 1 = non-blocking error shown in the transcript). Onboarding only proposes
# formatters that the project already has configured.
set -u
LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib"

input="$(cat)"
get() { printf '%s' "$input" | awk -v want="$1" -f "$LIB/json.awk"; }

cwd="$(get cwd)" || cwd="$PWD"
root="${CLAUDE_PROJECT_DIR:-$cwd}"
config="$root/.factory/config.yaml"
[ -f "$config" ] || exit 0
grep -q '^formatters:' "$config" || exit 0

path="$(get tool_input.file_path)" || exit 0
rel="$(FG_PATH="$path" FG_ROOT="$root" FG_CWD="$cwd" FG_HOME="${HOME:-}" awk -f "$LIB/paths.awk" -f "$LIB/relpath.awk" </dev/null)" || exit 0

records="$(awk -v block=formatters -v allowed="match,command" -f "$LIB/flowmap.awk" "$config")" || { echo "format.sh: invalid formatters block" >&2; exit 1; }
cmd="$(printf '%s\n' "$records" | awk -F'\t' -v rel="$rel" '
  $2 == "match" { m[$1] = $4 } $2 == "command" { c[$1] = $4 } $2 == "__entry__" { order[++n] = $1 }
  END { for (i = 1; i <= n; i++) print order[i] "\t" m[order[i]] "\t" c[order[i]] }' |
  while IFS='	' read -r name glob command; do
    # shellcheck disable=SC2254
    case "$rel" in $glob) printf '%s' "$command"; break ;; esac
  done)"
[ -n "$cmd" ] || exit 0

quoted="'$(printf '%s' "$rel" | sed "s/'/'\\\\''/g")'"
cmd="${cmd//\{file\}/$quoted}"
if out="$(cd "$root" && bash -c "$cmd" 2>&1)"; then exit 0; fi
printf 'format.sh: formatter failed for %s (edit kept):\n%s\n' "$rel" "$(printf '%s\n' "$out" | tail -n 15)" >&2
exit 1
