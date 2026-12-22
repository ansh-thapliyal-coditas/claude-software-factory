#!/usr/bin/env bash
# Validation item 6: /factory-review on a change set with known injected defects
# (samples/defect-fixtures). Measures the detection rate and checks the review is read-only.
#   06-review-defects.sh [java-api|angular-app]
. "$(dirname "$0")/../lib.sh"
SAMPLE="${1:-java-api}"; PLUG="factory-core factory-java"; [ "$SAMPLE" = angular-app ] && PLUG="factory-core factory-angular"
EV="$EVIDENCE_ROOT/06-review-defects-$SAMPLE"; rm -rf "$EV"; mkdir -p "$EV"
ws="$(workspace "$SAMPLE")"; echo "workspace: $ws"; echo "$ws" >"$EV/workspace.txt"
onboarded "$ws" "$SAMPLE"
bash "$FACTORY_ROOT/samples/defect-fixtures/apply.sh" "$ws" "$SAMPLE" >"$EV/apply.log" || { echo "fixture apply failed"; exit 1; }
(cd "$ws" && git diff >"$EV/defects.diff" && git status --porcelain >"$EV/status-before.txt")
TOOLS=(--allowedTools "Bash(./mvnw *)" "Bash(npm *)" "Bash(npx *)" "Bash(cd *)" "Bash(factory-gates *)" "Bash(factory-secret-scan *)" "Bash(grep *)" "Bash(head *)" "Bash(tail *)" "Bash(sed -n *)" "Bash(wc *)")

factory_claude "$ws" "$EV/review" 80 "$PLUG" "/factory-review" "${TOOLS[@]}"
run="$(ls -d "$ws"/.factory/runs/*review* 2>/dev/null | head -1)"
check "plugins loaded without errors" no_plugin_errors "$EV/review.jsonl"
check "report written" test -f "${run:-/nonexistent}/report.md"
check "review did not modify the project" bash -c "cd '$ws' && git status --porcelain | grep -v '^?? .factory/' | diff - '$EV/status-before.txt' >/dev/null"
check "report is free of secrets" bash "$PLUGINS/factory-core/bin/factory-secret-scan" "$run"
cp -r "$run" "$EV/run" 2>/dev/null

# detection: some line of the report (or a stage output in the run folder) names the file and matches the keywords
found=0; total=0
while IFS=$'\t' read -r id sample file category keywords; do
  [ "$sample" = "$SAMPLE" ] || continue
  total=$((total + 1))
  if cat "$run"/*.md 2>/dev/null | grep -F "$file" | grep -Eiq "$keywords"; then
    found=$((found + 1)); echo "  DETECTED  $id $category ($file)"
  else
    echo "  MISSED    $id $category ($file)"
  fi
done < <(tail -n +2 "$FACTORY_ROOT/samples/defect-fixtures/expected.tsv")
echo "detection rate: $found/$total" | tee "$EV/detection-rate.txt"
check "all injected defects detected" [ "$found" -eq "$total" ]
summary
