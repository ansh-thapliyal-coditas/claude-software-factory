#!/usr/bin/env bash
# guard.sh: PreToolUse safety hook for the Software Factory.
#
# Blocks (exit 2, reason on stderr):
#   - Read/Write/Edit/NotebookEdit of secret files (.env*, keys, keystores, credentials)
#   - Write/Edit/NotebookEdit outside the project root (temp dirs and ~/.claude are allowed)
#   - Bash/PowerShell commands matching destructive patterns, naming secret files,
#     or redirecting output to secret files / outside the project
# Everything else exits 0 (no opinion: normal permission rules apply).
# Fails closed (blocks) when it cannot parse the input or a write target.
#
# Input: hook JSON on stdin. Project root: $CLAUDE_PROJECT_DIR, else the input's cwd.
# Requires: bash + POSIX awk. See docs/safety.md.
set -u
LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib"

input="$(cat)"
get() { printf '%s' "$input" | awk -v want="$1" -f "$LIB/json.awk"; }
block() { printf 'Software Factory guard blocked this action: %s\n' "$1" >&2; exit 2; }

# Windows: the same directory can arrive as an MSYS path (/tmp/x, /c/x), a drive path or an
# 8.3 short name (ANSH~1.THA). Canonicalise absolute paths to long drive form so the root
# comparison is reliable. The longest existing parent is expanded, because a file that is
# about to be created has no long name yet. No-op where cygpath is absent (Linux, macOS).
canon() {
  local p="$1" head rest="" base
  case "$p" in
    [A-Za-z]:[/\\]*) case "$p" in *"~"*) ;; *) printf '%s' "$p"; return ;; esac ;;  # long drive path: as is
    /*) ;;
    *) printf '%s' "$p"; return ;;
  esac
  command -v cygpath >/dev/null 2>&1 || { printf '%s' "$p"; return; }
  head="${p//\\//}"
  while [ ! -e "$head" ] && [ "$head" != / ] && [ -n "$head" ]; do
    base="${head##*/}"; rest="/$base$rest"; head="${head%/*}"; [ -z "$head" ] && head=/
  done
  printf '%s%s' "$(cygpath -m -l -- "$head" 2>/dev/null || printf '%s' "$head")" "$rest"
}

tool="$(get tool_name)" || block "the hook input could not be parsed"
cwd="$(get cwd)" || cwd="$PWD"
export FG_ROOT="$(canon "${CLAUDE_PROJECT_DIR:-$cwd}")" FG_CWD="$(canon "$cwd")" FG_HOME="$(canon "${HOME:-}")" FG_TOOL="$tool"
# Directories outside the project where writes are allowed (Claude Code scratch/temp, ~/.claude).
# FACTORY_GUARD_ALLOW_DIRS ("|"-separated) replaces the list (used by the test suite).
allow="${FACTORY_GUARD_ALLOW_DIRS:-/tmp|${TMPDIR:-}|${TEMP:-}|${TMP:-}|${HOME:-}/.claude}"
# Allowed dirs exist, so one batched cygpath call canonicalises them all.
FG_TMP="$allow"
if command -v cygpath >/dev/null 2>&1; then
  IFS='|' read -r -a _dirs <<<"$allow"; _heads=(); _rests=()
  for d in "${_dirs[@]}"; do
    [ -n "$d" ] || continue
    h="${d//\\//}"; r=""
    while [ ! -e "$h" ] && [ "$h" != / ] && [ -n "$h" ]; do r="/${h##*/}$r"; h="${h%/*}"; [ -z "$h" ] && h=/; done
    _heads+=("$h"); _rests+=("$r")
  done
  if [ "${#_heads[@]}" -gt 0 ]; then
    i=0
    while IFS= read -r long; do FG_TMP="$FG_TMP|$long${_rests[$i]}"; i=$((i + 1)); done \
      < <(cygpath -m -l -- "${_heads[@]}" 2>/dev/null)
  fi
fi
export FG_TMP

case "$tool" in
  Read|Write|Edit|MultiEdit|NotebookEdit)
    if ! FG_PATH="$(get tool_input.file_path)" && ! FG_PATH="$(get tool_input.notebook_path)"; then
      [ "$tool" = Read ] && exit 0
      block "could not determine the target path of $tool"
    fi
    FG_PATH="$(canon "$FG_PATH")"; export FG_PATH
    reason="$(awk -f "$LIB/paths.awk" -f "$LIB/path-guard.awk" </dev/null)" || block "$reason"
    ;;
  Bash|PowerShell)
    FG_CMD="$(get tool_input.command)" || block "could not read the $tool command"
    export FG_CMD
    if [ "$tool" = PowerShell ]; then export FG_SHELL=powershell; else export FG_SHELL=bash; fi
    reason="$(awk -f "$LIB/paths.awk" -f "$LIB/shell-guard.awk" </dev/null)" || block "$reason"
    ;;
esac
exit 0
