#!/usr/bin/env bash
# run-gates.sh: deterministic quality-gate runner for the Software Factory.
#
#   run-gates.sh [--config <file>] <run-dir> [gate-name ...]
#
# Reads the `gates:` block of <project>/.factory/config.yaml (project = $FACTORY_PROJECT_DIR
# or the current directory), runs the selected gates (all when none are named) from the
# project root, and writes <run-dir>/gates.json plus redacted logs in <run-dir>/gate-logs/.
#
# --config reads another file instead (a proposed config that is not approved yet).
#
# Per gate status:
#   skipped         `skip: "<reason>"` is set, or a `requires:` executable is not on PATH
#   manual_review   `manual: true`
#   not_configured  no/empty/null command, or the gate name is not in the config
#   passed / failed exit code 0 / non-zero
# Overall result and exit code:
#   0 passed      every required gate passed
#   1 failed      at least one required gate failed
#   2 incomplete  no required gate failed, but at least one required gate did not run
#   3 config error, 64 usage error
# Built-in command alias: "factory:secret-scan" runs secret-scan.sh on the project.
# Requires: bash + POSIX awk.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB="$HERE/lib"

usage() { echo "usage: run-gates.sh [--config <file>] <run-dir> [gate-name ...]" >&2; exit 64; }
PROJECT_DIR="${FACTORY_PROJECT_DIR:-$PWD}"
CONFIG_NAME=.factory/config.yaml; CONFIG="$PROJECT_DIR/$CONFIG_NAME"
if [ "${1:-}" = "--config" ]; then [ $# -ge 2 ] || usage; CONFIG_NAME="$2"; CONFIG="$2"; shift 2; fi
[ $# -ge 1 ] || usage
RUN_DIR="$1"; shift
[ -f "$CONFIG" ] || { echo "run-gates: $CONFIG not found. Run /factory-onboard first." >&2; exit 3; }

records="$(awk -v block=gates -v allowed="command,required,requires,manual,skip" -f "$LIB/flowmap.awk" "$CONFIG")" || exit 3
mkdir -p "$RUN_DIR/gate-logs" || exit 3

field() { # field <gate> <key> -> prints "<type>\t<value>", returns 1 when absent
  printf '%s\n' "$records" | awk -F'\t' -v g="$1" -v k="$2" '$1 == g && $2 == k { print $3 "\t" $4; f = 1; exit } END { exit !f }'
}
val() { local r; r="$(field "$1" "$2")" || return 1; printf '%s' "${r#*	}"; }
typ() { local r; r="$(field "$1" "$2")" || return 1; printf '%s' "${r%%	*}"; }
js() { # JSON string literal (or null when the argument is the literal __null__)
  [ "$1" = "__null__" ] && { printf 'null'; return; }
  printf '%s' "$1" | awk 'BEGIN { ORS = ""; printf "\"" }
    { gsub(/\\/, "\\\\"); gsub(/"/, "\\\""); gsub(/\t/, "\\t"); gsub(/\r/, ""); gsub(/[\001-\010\013-\037]/, "")
      if (NR > 1) printf "\\n"; printf "%s", $0 }
    END { printf "\"" }'
}
now() { date -u +%Y-%m-%dT%H:%M:%SZ; }

configured="$(printf '%s\n' "$records" | awk -F'\t' '$2 == "__entry__" { print $1 }')"
if [ $# -gt 0 ]; then selected="$(printf '%s\n' "$@")"; else selected="$configured"; fi

started="$(now)"
entries=""; n_pass=0; n_fail=0; n_skip=0; n_nc=0; n_manual=0; req_fail=0; req_missing=0

while IFS= read -r gate; do
  [ -n "$gate" ] || continue
  status=""; reason="__null__"; cmd="__null__"; exit_code="null"; dur="null"; log="__null__"; tail_txt="__null__"
  required=false
  if printf '%s\n' "$configured" | grep -Fxq -- "$gate"; then
    [ "$(val "$gate" required 2>/dev/null)" = "true" ] && required=true
    if [ "$(typ "$gate" command 2>/dev/null)" = "s" ]; then cmd="$(val "$gate" command)"; [ -n "$cmd" ] || cmd="__null__"; fi
    if skip="$(val "$gate" skip)" && [ -n "$skip" ]; then
      status=skipped; reason="$skip"
    elif [ "$(val "$gate" manual 2>/dev/null)" = "true" ]; then
      status=manual_review; reason="manual: true in config (needs a human check)"
    elif [ "$cmd" = "__null__" ]; then
      status=not_configured; reason="no command configured"
    else
      if [ "$(typ "$gate" requires 2>/dev/null)" = "l" ]; then
        missing=""
        reqs="$(val "$gate" requires | tr '\037' '\n')"
        while IFS= read -r exe; do
          [ -n "$exe" ] && ! command -v "$exe" >/dev/null 2>&1 && missing="$missing $exe"
        done <<EOF
$reqs
EOF
        [ -n "$missing" ] && { status=skipped; reason="required tool not found on PATH:$missing"; }
      fi
    fi
  else
    status=not_configured; reason="gate is not defined in .factory/config.yaml"
  fi

  if [ -z "$status" ]; then
    run="$cmd"
    [ "$cmd" = "factory:secret-scan" ] && run="bash \"$HERE/secret-scan.sh\" ."
    safe="$(printf '%s' "$gate" | tr -c 'A-Za-z0-9_.-' '_')"
    raw="$(mktemp)"
    echo "[run-gates] $gate: $cmd" >&2
    t0="$(date +%s)"
    (cd "$PROJECT_DIR" && bash -c "$run") >"$raw" 2>&1 </dev/null
    exit_code=$?
    dur=$(( $(date +%s) - t0 ))
    log="gate-logs/$safe.log"
    bash "$HERE/secret-scan.sh" --redact <"$raw" >"$RUN_DIR/$log"
    rm -f "$raw"
    tail_txt="$(tail -n 40 "$RUN_DIR/$log")"
    if [ "$exit_code" -eq 0 ]; then status=passed; else status=failed; fi
  fi

  case "$status" in
    passed) n_pass=$((n_pass + 1)) ;;
    failed) n_fail=$((n_fail + 1)); [ "$required" = true ] && req_fail=1 ;;
    skipped) n_skip=$((n_skip + 1)); [ "$required" = true ] && req_missing=1 ;;
    not_configured) n_nc=$((n_nc + 1)); [ "$required" = true ] && req_missing=1 ;;
    manual_review) n_manual=$((n_manual + 1)); [ "$required" = true ] && req_missing=1 ;;
  esac
  echo "[run-gates] $gate -> $status" >&2

  [ "$cmd" != "__null__" ] && cmd="$(printf '%s' "$cmd" | bash "$HERE/secret-scan.sh" --redact)"
  entry="    {\"name\": $(js "$gate"), \"status\": \"$status\", \"required\": $required, \"command\": $(js "$cmd"), \"exit_code\": $exit_code, \"duration_s\": $dur, \"reason\": $(js "$reason"), \"log\": $(js "$log"), \"output_tail\": $(js "$tail_txt")}"
  if [ -z "$entries" ]; then entries="$entry"; else entries="$entries,
$entry"; fi
done <<EOF
$selected
EOF

if [ $req_fail -eq 1 ]; then result=failed; rc=1
elif [ $req_missing -eq 1 ]; then result=incomplete; rc=2
else result=passed; rc=0; fi

cat >"$RUN_DIR/gates.json" <<EOF
{
  "schema": 1,
  "generated_by": "factory-core/scripts/run-gates.sh",
  "config": $(js "$CONFIG_NAME"),
  "started_at": "$started",
  "finished_at": "$(now)",
  "result": "$result",
  "summary": {"passed": $n_pass, "failed": $n_fail, "skipped": $n_skip, "not_configured": $n_nc, "manual_review": $n_manual},
  "gates": [
$entries
  ]
}
EOF
echo "[run-gates] result: $result (wrote $RUN_DIR/gates.json)" >&2
exit $rc
