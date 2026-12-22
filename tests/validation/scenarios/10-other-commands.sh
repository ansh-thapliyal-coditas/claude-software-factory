#!/usr/bin/env bash
# Definition of Done 4: the workflows without a scenario of their own.
#   10-other-commands.sh <security|performance|release|test|refactor>
# security, performance, release: read-only, run to their report.
# test: runs to its report; only test sources may change (the brief sets no checkpoint for it).
# refactor: runs to its approval checkpoint, with no source change before it.
. "$(dirname "$0")/../lib.sh"
CMD="${1:?command}"; ARG=""
case "$CMD" in
  security|performance|test) ARG=" src/main/java/com/example/library/book" ;;
  refactor) ARG=" src/main/java/com/example/library/book/BookService.java" ;;
  release) ;;
  *) echo "unknown command: $CMD" >&2; exit 64 ;;
esac
EV="$EVIDENCE_ROOT/10-$CMD"; rm -rf "$EV"; mkdir -p "$EV"
ws="$(workspace java-api)"; echo "workspace: $ws"; onboarded "$ws" java-api
TOOLS=(--allowedTools "Bash(./mvnw *)" "Bash(cd *)" "Bash(grep *)" "Bash(head *)" "Bash(tail *)" "Bash(sed -n *)" "Bash(wc *)")
factory_claude "$ws" "$EV/session" 80 "factory-core factory-java" "/factory-$CMD$ARG" "${TOOLS[@]}"
run="$(ls -d "$ws"/.factory/runs/*"$CMD"* 2>/dev/null | head -1)"
check "$CMD: plugins loaded without errors" no_plugin_errors "$EV/session.jsonl"
check "$CMD: run folder created" [ -n "$run" ]
check "$CMD: no change outside what the workflow allows" [ -z "$(cd "$ws" && git status --porcelain -- . ':!.factory' $([ "$CMD" = test ] && echo ':!src/test'))" ]
check "$CMD: nothing committed" [ "$(cd "$ws" && git rev-list --count HEAD)" = "$(cat "$ws/.factory-baseline-count")" ]
case "$CMD" in
  refactor) check "$CMD: stops and asks for approval" grep -qi 'approve' "$EV/session.txt" ;;
  *) check "$CMD: report written" test -f "${run:-/nonexistent}/report.md"
     # performance runs gates only when a measurement needs them
     [ "$CMD" = performance ] || check "$CMD: gates.json written" test -f "${run:-/nonexistent}/gates.json" ;;
esac
[ "$CMD" = release ] && check "release: GO / NO-GO stated" grep -Eq '\b(NO-GO|GO WITH RISKS|GO)\b' "${run:-/nonexistent}/report.md"
if [ "$CMD" = test ]; then
  check "test: tests added" [ -n "$(cd "$ws" && git status --porcelain -- src/test)" ]
  (cd "$ws" && git add -N src/test && git diff -- src/test >"$EV/tests.diff")
fi
check "$CMD: run folder is free of secrets" bash "$PLUGINS/factory-core/bin/factory-secret-scan" "${run:-/nonexistent}"
cp -r "$run" "$EV/run" 2>/dev/null
summary
