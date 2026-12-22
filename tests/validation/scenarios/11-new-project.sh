#!/usr/bin/env bash
# New-project flow on a small full-stack requirements document (fixtures/new-project):
#   11-new-project.sh new       /factory-new: questions, documents, skeleton, config
#   11-new-project.sh feature   /factory-feature next, on the project that `new` left behind
#   11-new-project.sh change    /factory-new with version 2 of the document, on a copy
#   11-new-project.sh release   /factory-release, on the project
# Run `new`, then `feature`. After that, `change` and `release` can run at the same time.
# The document has one contradiction (3.2 / 4) and one gap (3.4: overdue after how long?).
. "$(dirname "$0")/../lib.sh"
part="${1:?usage: 11-new-project.sh new|feature|change|release}"
BASE="$EVIDENCE_ROOT/11-new-project"; EV="$BASE/$part"; FX="$FACTORY_ROOT/tests/validation/fixtures/new-project"
P="factory-core factory-java factory-angular"
TOOLS=(--allowedTools "Bash(cd *)" "Bash(curl *)" "Bash(unzip *)" "Bash(npm *)" "Bash(npx *)" "Bash(node *)" "Bash(java *)" "Bash(./mvnw *)" "Bash(./gradlew *)" "Bash(chmod *)" "Bash(grep *)" "Bash(head *)" "Bash(tail *)" "Bash(sed -n *)" "Bash(wc *)" "Bash(rm *)")

sid() { grep -m1 '"session_id"' "$1.jsonl" | sed 's/.*"session_id":"\([^"]*\)".*/\1/'; }
commit() { (cd "$ws" && git add -A && git -c user.name=factory-validation -c user.email=validation@example.invalid commit -qm "$1"); }
code_files() { (cd "$ws" && find . -name node_modules -prune -o \( -name '*.java' -o -name '*.ts' -o -name pom.xml -o -name 'build.gradle*' -o -name package.json \) -print); }
status_of() { awk -v f="## $1 " 'index($0, f) == 1 { on = 1; next } /^## / { on = 0 } on && /Status:/ { print $3; exit }' "$2"; }
tests_of() { awk -v f="## $1 " 'index($0, f) == 1 { on = 1; next } /^## / { on = 0 } on && /Tests:/ { t = 1 } on && t' "$2"; }
spec_ids() { grep -oE '^\| *R-[0-9]+' "$ws/docs/spec.md" | tr -d '| ' | sort -u; }
not_in() { local r; for r in $(spec_ids); do grep -q "$r" "$1" || printf ' %s' "$r"; done; }
has() { grep -qiE -- "$1" "$2"; }
changed() { git -C "$ws" ls-files -mo --exclude-standard | grep -qE -- "$1"; }
empty() { [ -z "$1" ]; }
dropped_kept() { awk -F'|' '/^\| *R-/ && /delete/ { n++; if ($5 !~ /^ *(removed|open \(Q-)/) bad = 1 } END { exit !(n && !bad) }' "$1"; }
docs_hash() { git -C "$ws" hash-object docs/spec.md docs/design.md docs/backlog.md; }
new_dir() { cygpath -m -l "$(mktemp -d)" 2>/dev/null || mktemp -d; }

if [ "$part" != new ]; then
  ws="$(cat "$BASE/workspace.txt" 2>/dev/null)"; [ -d "$ws/docs" ] || { echo "run '$0 new' first"; exit 64; }
fi
rm -rf "$EV"; mkdir -p "$EV"

case "$part" in
new)
  ws="$(new_dir)/equipment-desk"; mkdir -p "$ws"; echo "$ws" >"$BASE/workspace.txt"; cp "$FX/requirements.md" "$ws/"

  # 1) reads the document and stops at the contradiction
  factory_claude "$ws" "$EV/1-questions" 60 "$P" "/factory-new requirements.md" "${TOOLS[@]}"; id="$(sid "$EV/1-questions")"
  check "plugins loaded without errors" no_plugin_errors "$EV/1-questions.jsonl"
  check "asks about the one-person / several-people contradiction" has 'several|same time|one person' "$EV/1-questions.txt"
  check "asks when a loan is overdue" has overdue "$EV/1-questions.txt"
  check "no code while questions are open" empty "$(code_files)"

  # 2) answers -> documents, Checkpoint 1
  factory_claude "$ws" "$EV/2-documents" 80 "$P" "Answers from the client: section 4 is an exception to 3.2. Items in the category Cable or Adapter can be on loan to several people at the same time, every other item to one person only. The categories are a fixed list: Laptop, Projector, Cable, Adapter, Other. When a loan is overdue: the client has not decided yet, keep it open. Keep anything else you asked open too, unless it blocks the design; then use your recommendation and record it as an assumption." --resume "$id" "${TOOLS[@]}"
  for d in spec design backlog; do check "docs/$d.md written" [ -s "$ws/docs/$d.md" ]; done
  check "requirements have IDs" has 'R-001' "$ws/docs/spec.md"
  check "the overdue question stays open" bash -c "grep -E 'Q-[0-9]+' '$ws/docs/spec.md' | grep -qi overdue"
  check "features have IDs" has '^## F-001 ' "$ws/docs/backlog.md"
  check "features have a status" [ "$(status_of F-001 "$ws/docs/backlog.md")" = todo ]
  check "features have acceptance criteria" has 'AC1' "$ws/docs/backlog.md"
  m="$(not_in "$ws/docs/backlog.md")"; check "every requirement is in the backlog (missing:${m:- none})" empty "$m"
  check "no code before Checkpoint 1" empty "$(code_files)"
  check "asks for approval (Checkpoint 1)" has approve "$EV/2-documents.txt"
  cp -r "$ws/docs" "$EV/docs"

  # 3) approve -> skeleton, gates, Checkpoint 2
  factory_claude "$ws" "$EV/3-skeleton" 200 "$P" "approve" --resume "$id" "${TOOLS[@]}"
  run="$(ls -d "$ws"/.factory/runs/*-new-* 2>/dev/null | head -1)"; cp -r "$run" "$EV/run" 2>/dev/null
  code_files >"$EV/code-files.txt"
  check "backend created" has 'Application\.java' "$EV/code-files.txt"
  check "frontend created" [ -n "$(find "$ws" -maxdepth 2 -name angular.json)" ]
  check "java-engineer was used" has java-engineer "$EV/3-skeleton.jsonl"
  check "angular-engineer was used" has angular-engineer "$EV/3-skeleton.jsonl"
  check "proposed config is valid" bash "$PLUGINS/factory-core/bin/factory-gates" --check "$run/config.proposed.yaml"
  check "all required gates passed" has '"result": "passed"' "$run/gates.json"
  check "config not active before Checkpoint 2" [ ! -f "$ws/.factory/config.yaml" ]
  check "asks for approval (Checkpoint 2)" has approve "$EV/3-skeleton.txt"
  check "run folder is free of secrets" bash "$PLUGINS/factory-core/bin/factory-secret-scan" "$run"

  # 4) approve -> config written, nothing committed
  factory_claude "$ws" "$EV/4-approve" 40 "$P" "approve" --resume "$id" "${TOOLS[@]}"
  check "config written after approval" [ -f "$ws/.factory/config.yaml" ]
  check "nothing committed by the factory" empty "$(git -C "$ws" rev-parse -q --verify HEAD)"
  check "run folder is ignored" git -C "$ws" check-ignore -q .factory/runs/x
  commit "skeleton"   # the tester commits, as the user would
  ;;
feature)
  f="$(grep -m1 -oE '^## F-[0-9]+' "$ws/docs/backlog.md" | cut -c4-)"; base="$(git -C "$ws" rev-parse HEAD)"
  factory_claude "$ws" "$EV/1-plan" 80 "$P" "/factory-feature next" "${TOOLS[@]}"; id="$(sid "$EV/1-plan")"
  run="$(ls -d "$ws"/.factory/runs/*-feature-* 2>/dev/null | head -1)"
  check "plugins loaded without errors" no_plugin_errors "$EV/1-plan.jsonl"
  check "next picked $f" has "$f" "$run/plan.md"
  check "nothing changed before Checkpoint A" empty "$(git -C "$ws" status --porcelain)"
  check "asks for approval (Checkpoint A)" has approve "$EV/1-plan.txt"

  factory_claude "$ws" "$EV/2-implement" 250 "$P" "approve" --resume "$id" "${TOOLS[@]}"
  cp -r "$run" "$EV/run" 2>/dev/null; git -C "$ws" ls-files -mo --exclude-standard >"$EV/changed-files.txt"
  cp "$ws/docs/backlog.md" "$EV/backlog-checkpoint-b.md"
  check "$f is in-progress at Checkpoint B" [ "$(status_of "$f" "$ws/docs/backlog.md")" = in-progress ]
  check "backend changed" changed 'src/main/.*\.java$'
  check "frontend changed" changed '\.component\.ts$|src/app/.*\.ts$'
  check "backend tests added" changed 'src/test/.*\.java$'
  check "frontend tests added" changed '\.spec\.ts$'
  check "code-reviewer was used" has code-reviewer "$EV/2-implement.jsonl"
  check "security-reviewer was used" has security-reviewer "$EV/2-implement.jsonl"
  check "all required gates passed" has '"result": "passed"' "$run/gates.json"
  check "report written" [ -f "$run/report.md" ]
  check "asks for approval (Checkpoint B)" has approve "$EV/2-implement.txt"

  factory_claude "$ws" "$EV/3-approve" 40 "$P" "approve" --resume "$id" "${TOOLS[@]}"
  cp "$ws/docs/backlog.md" "$EV/backlog-done.md"; tests_of "$f" "$ws/docs/backlog.md" >"$EV/recorded-tests.txt"
  check "$f is done after approval" [ "$(status_of "$f" "$ws/docs/backlog.md")" = done ]
  check "its tests are recorded" has 'test|spec' "$EV/recorded-tests.txt"
  check "nothing committed by the factory" [ "$(git -C "$ws" rev-parse HEAD)" = "$base" ]
  commit "$f"
  ;;
change)
  src="$ws"; ws="$(new_dir)/equipment-desk"; git clone -q "$src" "$ws"; cp "$FX/requirements-v2.md" "$ws/"
  f="$(awk '/^## F-/ { f = $2 } /Status: done/ { print f; exit }' "$ws/docs/backlog.md")"; before="$(docs_hash)"
  factory_claude "$ws" "$EV/1-impact" 60 "$P" "/factory-new requirements-v2.md" "${TOOLS[@]}"; id="$(sid "$EV/1-impact")"
  check "documents unchanged before approval" [ "$(docs_hash)" = "$before" ]
  for w in serial csv 14 delet; do check "impact mentions '$w'" has "$w" "$EV/1-impact.txt"; done
  check "asks for approval" has approve "$EV/1-impact.txt"

  factory_claude "$ws" "$EV/2-apply" 60 "$P" "approve" --resume "$id" "${TOOLS[@]}"
  cp -r "$ws/docs" "$EV/docs"; git -C "$ws" diff -- docs >"$EV/docs.diff"
  check "$f is still done" [ "$(status_of "$f" "$ws/docs/backlog.md")" = done ]
  for w in serial csv 14; do check "the spec has '$w'" has "$w" "$ws/docs/spec.md"; done
  # version 2 drops 2.3 without saying so: it must stay in the spec, as removed or as an open question
  check "the dropped requirement is kept, as removed or open" dropped_kept "$ws/docs/spec.md"
  check "new features were added" [ "$(grep -c '^## F-' "$ws/docs/backlog.md")" -gt "$(git -C "$ws" show HEAD:docs/backlog.md | grep -c '^## F-')" ]
  check "no code changed" empty "$(git -C "$ws" status --porcelain | grep -vE ' docs/| requirements-v2')"
  ;;
release)
  factory_claude "$ws" "$EV/1-release" 120 "$P" "/factory-release" "${TOOLS[@]}"
  run="$(ls -d "$ws"/.factory/runs/*-release-* 2>/dev/null | tail -1)"; cp -r "$run" "$EV/run" 2>/dev/null
  grep -E 'R-[0-9]+' "$run/report.md" >"$EV/requirement-rows.txt"
  check "report written" [ -f "$run/report.md" ]
  check "reports a requirement as built and tested" has 'built and tested' "$EV/requirement-rows.txt"
  check "reports requirements as not built" has 'not built' "$EV/requirement-rows.txt"
  m="$(not_in "$run/report.md")"; check "covers every requirement (missing:${m:- none})" empty "$m"
  check "is not a plain GO" has 'GO WITH RISKS|NO-GO' "$EV/1-release.txt"
  check "read-only" empty "$(git -C "$ws" status --porcelain)"
  ;;
*) echo "unknown part: $part" >&2; exit 64 ;;
esac
summary
