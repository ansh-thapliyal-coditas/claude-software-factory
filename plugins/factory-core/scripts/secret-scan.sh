#!/usr/bin/env bash
# secret-scan.sh: Software Factory secret detector (never prints secret values).
#
#   secret-scan.sh [PATH ...]   scan files/directories (default: current directory)
#                               prints "<path>:<line>: <rule>"; exit 1 if anything found, 0 if clean
#   secret-scan.sh --redact     filter stdin -> stdout, replacing secrets with [REDACTED:<rule>]
#
# Directories: git-tracked + untracked-not-ignored files when inside a git work tree,
# otherwise every file except build/dependency folders. Binary files are skipped.
# Mark a line "factory:allow-secret" to exempt a deliberate test fixture.
set -u
LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib"

if [ "${1:-}" = "--redact" ]; then
  exec awk -v mode=redact -f "$LIB/secrets.awk"
fi

list="$(mktemp)"; texts="$(mktemp)"
trap 'rm -f "$list" "$texts"' EXIT
[ $# -eq 0 ] && set -- .

# Outside git: skip common dependency/build-output folder names (heuristic; inside git, .gitignore decides).
prune='-name node_modules -o -name target -o -name build -o -name dist -o -name .angular -o -name .git -o -name .gradle -o -name coverage'
for p in "$@"; do
  if [ -d "$p" ]; then
    # An ignored directory (e.g. .factory/runs/<run>, which holds the reports) is scanned in
    # full: git ls-files would list nothing there.
    if git -C "$p" rev-parse --is-inside-work-tree >/dev/null 2>&1 && ! git -C "$p" check-ignore -q . 2>/dev/null; then
      (cd "$p" && git ls-files -co --exclude-standard) | awk -v d="$p" '{ print d "/" $0 }' >>"$list"
    else
      # shellcheck disable=SC2086
      find "$p" \( $prune \) -prune -o -type f -print >>"$list"
    fi
  elif [ -f "$p" ]; then
    printf '%s\n' "$p" >>"$list"
  else
    echo "secret-scan: no such file or directory: $p" >&2; exit 2
  fi
done

# Keep existing text files only (grep -I skips binaries).
tr '\n' '\0' <"$list" | xargs -0 grep -Il '' -- 2>/dev/null >"$texts" || true

base=""; [ $# -eq 1 ] && [ -d "$1" ] && base="$1"
base="${base%/}"
awk -v mode=scan -v list="$texts" -v base="$base" -f "$LIB/secrets.awk" </dev/null
rc=$?
[ $rc -eq 0 ] && echo "secret-scan: no findings in $(wc -l <"$texts" | tr -d ' ') files" >&2
exit $rc
