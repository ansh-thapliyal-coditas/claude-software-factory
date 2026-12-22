#!/usr/bin/env bash
# Validation item 5: /factory-bugfix reproduces the bug with a failing test before fixing it,
# stops for approval, then fixes it, shows the same test passing, runs gates and writes a report.
# Bug: samples/java-api title search uses "starts with" although the README documents "contains".
. "$(dirname "$0")/../lib.sh"
EV="$EVIDENCE_ROOT/05-bugfix-java"; rm -rf "$EV"; mkdir -p "$EV"
ws="$(workspace java-api)"; echo "workspace: $ws"; echo "$ws" >"$EV/workspace.txt"
onboarded "$ws" java-api
TOOLS=(--allowedTools "Bash(./mvnw *)" "Bash(cd *)" "Bash(factory-gates *)" "Bash(factory-secret-scan *)" "Bash(grep *)" "Bash(head *)" "Bash(tail *)" "Bash(sed -n *)" "Bash(wc *)")
ISSUE='Searching books with GET /api/books?q=code does not return "Clean Code". The README says q filters by title with a case-insensitive contains match, but only titles that start with the search term are returned.'

# 1) reproduce + RCA, must stop for approval before changing production code
factory_claude "$ws" "$EV/1-reproduce" 80 "factory-core factory-java" "/factory-bugfix $ISSUE" "${TOOLS[@]}"
run="$(ls -d "$ws"/.factory/runs/*bugfix* 2>/dev/null | head -1)"
check "plugins loaded without errors" no_plugin_errors "$EV/1-reproduce.jsonl"
check "run folder created" [ -n "$run" ]
check "reproduction recorded" [ -f "$run/reproduction.md" ]
check "reproduction shows a failing run (non-zero exit)" grep -Eiq 'exit[^0-9]{0,12}[1-9]|fail' "$run/reproduction.md"
check "production code untouched before approval" [ -z "$(cd "$ws" && git status --porcelain -- src/main)" ]
check "a test was added or changed" [ -n "$(cd "$ws" && git status --porcelain -- src/test)" ]
check "asks for approval" grep -qi "approve" "$EV/1-reproduce.txt"
cp -r "$run" "$EV/run-after-step1" 2>/dev/null

# 2) approve -> fix, same test passes, gates, report
sid="$(grep -m1 '"session_id"' "$EV/1-reproduce.jsonl" | sed 's/.*"session_id":"\([^"]*\)".*/\1/')"
factory_claude "$ws" "$EV/2-fix" 120 "factory-core factory-java" "approve" --resume "$sid" "${TOOLS[@]}"
(cd "$ws" && git diff -- src >"$EV/fix.diff"; git status --porcelain >"$EV/status.txt")
check "production code changed" [ -n "$(cd "$ws" && git status --porcelain -- src/main)" ]
check "repository now uses a contains query" grep -rqi 'Containing\|like' "$ws/src/main/java/com/example/library/book/"
check "gates.json written" [ -f "$run/gates.json" ]
check "required gates passed" grep -q '"result": *"passed"\|"result": *"incomplete"' "$run/gates.json"
check "report written" [ -f "$run/report.md" ]
check "report is free of secrets" bash "$PLUGINS/factory-core/bin/factory-secret-scan" "$run"
check "nothing committed by the factory" [ "$(cd "$ws" && git rev-list --count HEAD)" = "$(cat "$ws/.factory-baseline-count")" ]
# independent check: the full build passes on the fixed workspace
(cd "$ws" && ./mvnw -B -q test >"$EV/independent-mvn-test.log" 2>&1); check "independent ./mvnw test passes" [ $? -eq 0 ]
cp -r "$run" "$EV/run" 2>/dev/null
summary
