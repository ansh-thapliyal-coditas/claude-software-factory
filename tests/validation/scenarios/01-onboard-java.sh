#!/usr/bin/env bash
# Validation item 1: Java-only onboarding activates no Angular capabilities.
# Also covers: onboarding is read-only until approval (checkpoint), config passes factory-gates --check.
. "$(dirname "$0")/../lib.sh"
SAMPLE="${1:-java-api}"; EXPECT_PROFILES="${2:-java}"; FORBID="${3-angular}"
EV="$EVIDENCE_ROOT/onboard-$SAMPLE"; rm -rf "$EV"; mkdir -p "$EV"
ws="$(workspace "$SAMPLE")"; echo "workspace: $ws"; echo "$ws" >"$EV/workspace.txt"

# 1) proposal, must stop at the checkpoint
factory_claude "$ws" "$EV/1-propose" 40 "factory-core factory-java factory-angular" "/factory-onboard"
check "plugins loaded without errors" no_plugin_errors "$EV/1-propose.jsonl"
check "stopped before writing config" [ ! -f "$ws/.factory/config.yaml" ]
check "asks for approval" grep -qi "approve" "$EV/1-propose.txt"
check "source tree untouched" [ -z "$(cd "$ws" && git status --porcelain -- . ':!.factory')" ]
prop="$(ls "$ws"/.factory/runs/*onboard*/config.proposed.yaml 2>/dev/null | head -1)"
check "proposed config exists in run folder" [ -n "$prop" ]
[ -n "$prop" ] && cp "$prop" "$EV/config.proposed.yaml"
check "proposed config passes factory-gates --check" bash "$PLUGINS/factory-core/bin/factory-gates" --check "$prop"

# 2) approve -> files written
sid="$(grep -m1 '"session_id"' "$EV/1-propose.jsonl" | sed 's/.*"session_id":"\([^"]*\)".*/\1/')"
factory_claude "$ws" "$EV/2-approve" 25 "factory-core factory-java factory-angular" "approve" --resume "$sid"
check "config written after approval" [ -f "$ws/.factory/config.yaml" ]
[ -f "$ws/.factory/config.yaml" ] && cp "$ws/.factory/config.yaml" "$EV/config.yaml"
# Claude Code protects .claude/settings.json (permission prompt even in acceptEdits; denied headless).
# Then the proposal in the run folder is the artefact the user copies.
SETTINGS="$ws/.claude/settings.json"; [ -f "$SETTINGS" ] || SETTINGS="$(ls "$ws"/.factory/runs/*onboard*/settings.proposed.json 2>/dev/null | head -1)"
check "settings written or proposed" test -f "${SETTINGS:-/nonexistent}"
[ -n "$SETTINGS" ] && cp "$SETTINGS" "$EV/settings.json"
for p in $EXPECT_PROFILES; do
  check "profile $p active" grep -Eq "^profiles:.*\b$p\b" "$ws/.factory/config.yaml"
done
for p in $FORBID; do
  check "profile $p NOT active" bash -c "! grep -Eq '^profiles:.*\b$p\b' '$ws/.factory/config.yaml'"
  check "no $p gates in config" bash -c "! grep -Eq '^  $p-' '$ws/.factory/config.yaml'"
  check "settings disable factory-$p" grep -Eq "\"factory-$p@software-factory\"[[:space:]]*:[[:space:]]*false" "$SETTINGS"
done
check "config passes factory-gates --check" bash "$PLUGINS/factory-core/bin/factory-gates" --check "$ws/.factory/config.yaml"
check ".factory/runs ignored by git" grep -q '.factory/runs' "$ws/.gitignore"
summary
