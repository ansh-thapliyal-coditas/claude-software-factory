#!/usr/bin/env bash
# Validation item 7: the gate runner on real samples, with the configs onboarding produced
# (tests/validation/fixtures/<sample>/config.yaml). Deterministic: no Claude session.
# Checks gates.json is well-formed and every status matches what the environment allows.
#   07-gates-real.sh [java-api|angular-app]
. "$(dirname "$0")/../lib.sh"
SAMPLE="${1:-java-api}"
EV="$EVIDENCE_ROOT/07-gates-$SAMPLE"; rm -rf "$EV"; mkdir -p "$EV"
ws="$(workspace "$SAMPLE")"; echo "workspace: $ws"; onboarded "$ws" "$SAMPLE"
J="$PLUGINS/factory-core/scripts/lib/json.awk"
(cd "$ws" && FACTORY_PROJECT_DIR="$ws" bash "$PLUGINS/factory-core/bin/factory-gates" "$ws/.factory/runs/gates-check" >"$EV/runner.out" 2>&1); rc=$?
GJ="$ws/.factory/runs/gates-check/gates.json"
cp "$GJ" "$EV/gates.json" 2>/dev/null; cp -r "$ws/.factory/runs/gates-check/gate-logs" "$EV/" 2>/dev/null
jget() { awk -v want="$1" -f "$J" <"$GJ"; }
check "gates.json written" test -f "$GJ"
check "gates.json parses (result field)" jget result
echo "runner exit $rc; result $(jget result)"
i=0
while name="$(jget "gates.$i.name")"; do
  st="$(jget "gates.$i.status")"; req="$(jget "gates.$i.required")"; reason="$(jget "gates.$i.reason")"
  printf '  %-22s %-15s required=%-5s %s\n' "$name" "$st" "$req" "$reason"
  check "gate $name has a known status" bash -c "case '$st' in passed|failed|skipped|not_configured|manual_review) exit 0;; *) exit 1;; esac"
  [ "$req" = true ] && check "required gate $name passed" [ "$st" = passed ]
  i=$((i + 1))
done
check "runner exit code matches result" bash -c "case '$(jget result):$rc' in passed:0|failed:1|incomplete:2) exit 0;; *) exit 1;; esac"
check "gate logs are free of secrets" bash "$PLUGINS/factory-core/bin/factory-secret-scan" "$ws/.factory/runs/gates-check"
summary
