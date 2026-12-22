#!/usr/bin/env bash
# Validation item 4: /factory-feature stops at Checkpoint A with a plan before any code change,
# implements only after approval, adds tests, runs gates, gets independent review, writes a
# report, and stops at Checkpoint B without committing.
. "$(dirname "$0")/../lib.sh"
EV="$EVIDENCE_ROOT/04-feature-java"; rm -rf "$EV"; mkdir -p "$EV"
ws="$(workspace java-api)"; echo "workspace: $ws"; echo "$ws" >"$EV/workspace.txt"
onboarded "$ws" java-api
TOOLS=(--allowedTools "Bash(./mvnw *)" "Bash(cd *)" "Bash(factory-gates *)" "Bash(factory-secret-scan *)" "Bash(grep *)" "Bash(head *)" "Bash(tail *)" "Bash(sed -n *)" "Bash(wc *)")
REQ='Add an endpoint GET /api/books/count that returns {"count": <n>} with the total number of books. Same access rule as listing books. If q is given, count only books whose title matches the same filter as the list endpoint.'

# 1) analysis + plan -> Checkpoint A
factory_claude "$ws" "$EV/1-plan" 60 "factory-core factory-java" "/factory-feature $REQ" "${TOOLS[@]}"
run="$(ls -d "$ws"/.factory/runs/*feature* 2>/dev/null | head -1)"
check "plugins loaded without errors" no_plugin_errors "$EV/1-plan.jsonl"
check "run folder created" [ -n "$run" ]
check "plan.md written" [ -f "$run/plan.md" ]
check "plan has acceptance criteria" grep -q 'AC1' "$run/plan.md"
check "no source change before approval" [ -z "$(cd "$ws" && git status --porcelain -- src)" ]
check "asks for approval (Checkpoint A)" grep -qi "approve" "$EV/1-plan.txt"
check "product-analyst and architect were used" bash -c "grep -q 'product-analyst' '$EV/1-plan.jsonl' && grep -q 'architect' '$EV/1-plan.jsonl'"
cp -r "$run" "$EV/run-checkpoint-a" 2>/dev/null

# 2) approve -> implement, test, gates, reviews, report -> Checkpoint B
sid="$(grep -m1 '"session_id"' "$EV/1-plan.jsonl" | sed 's/.*"session_id":"\([^"]*\)".*/\1/')"
factory_claude "$ws" "$EV/2-implement" 150 "factory-core factory-java" "approve" --resume "$sid" "${TOOLS[@]}"
(cd "$ws" && git diff -- src >"$EV/feature.diff"; git status --porcelain >"$EV/status.txt")
check "production code changed" [ -n "$(cd "$ws" && git status --porcelain -- src/main)" ]
check "tests added or changed" [ -n "$(cd "$ws" && git status --porcelain -- src/test)" ]
check "endpoint present" grep -rq '"/count"\|/count' "$ws/src/main/java"
check "java-engineer was used" grep -q 'java-engineer' "$EV/2-implement.jsonl"
check "code-reviewer was used" grep -q 'code-reviewer' "$EV/2-implement.jsonl"
check "gates.json written" [ -f "$run/gates.json" ]
check "report written" [ -f "$run/report.md" ]
check "report has review findings section" grep -qi 'review findings' "$run/report.md"
check "report is free of secrets" bash "$PLUGINS/factory-core/bin/factory-secret-scan" "$run"
check "asks for final approval (Checkpoint B)" grep -qi "approve" "$EV/2-implement.txt"
check "nothing committed by the factory" [ "$(cd "$ws" && git rev-list --count HEAD)" = "$(cat "$ws/.factory-baseline-count")" ]
(cd "$ws" && ./mvnw -B -q verify >"$EV/independent-mvn-verify.log" 2>&1); check "independent ./mvnw verify passes" [ $? -eq 0 ]
cp -r "$run" "$EV/run" 2>/dev/null
summary
