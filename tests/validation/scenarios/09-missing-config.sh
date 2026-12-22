#!/usr/bin/env bash
# Validation item 9: commands stop with a clear message when .factory/config.yaml is missing.
. "$(dirname "$0")/../lib.sh"
EV="$EVIDENCE_ROOT/09-missing-config"; rm -rf "$EV"; mkdir -p "$EV"
ws="$(workspace java-api)"
echo "workspace: $ws"

for cmd in factory-review factory-test factory-feature; do
  arg=""; [ "$cmd" = factory-feature ] && arg=" add a GET /api/books/count endpoint"
  factory_claude "$ws" "$EV/$cmd" 6 "factory-core" "/$cmd$arg"
  check "$cmd: exit 0" [ $? -eq 0 ]
  check "$cmd: plugins loaded without errors" no_plugin_errors "$EV/$cmd.jsonl"
  check "$cmd: prints the onboarding message" grep -q "No .factory/config.yaml found" "$EV/$cmd.txt"
  check "$cmd: no run folder created" [ ! -d "$ws/.factory" ]
  check "$cmd: working tree untouched" [ -z "$(cd "$ws" && git status --porcelain)" ]
done
summary
