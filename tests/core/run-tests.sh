#!/usr/bin/env bash
# Tests for factory-core scripts: json.awk, flowmap.awk, guard.sh, secret-scan.sh,
# run-gates.sh, format.sh. Pure bash + awk; no network, no Claude.
#   tests/core/run-tests.sh            all sections, at the same time
#   tests/core/run-tests.sh guard      one section: lib, guard, scan, gates or format
#   AWK_POSIX=1 tests/core/run-tests.sh  run with `gawk --posix` as awk (portability check)
set -u
SECTIONS="lib guard scan gates format"
if [ $# -eq 0 ]; then
  out="$(mktemp -d)"; trap 'rm -rf "$out"' EXIT
  for s in $SECTIONS; do bash "${BASH_SOURCE[0]}" "$s" >"$out/$s" 2>&1 & done; wait
  for s in $SECTIONS; do cat "$out/$s"; done
  # a section without its result line crashed: count it as a failure
  for s in $SECTIONS; do grep "^$s: " "$out/$s" || echo "$s: 0 passed, 1 failed"; done |
    awk '{ p += $2; f += $4 } END { printf "core tests: %d passed, %d failed\n", p, f; exit f > 0 }'
  exit $?
fi
case " $SECTIONS " in *" $1 "*) SECTION="$1" ;; *) echo "unknown section: $1 (use: $SECTIONS)" >&2; exit 64 ;; esac
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
S="$ROOT/plugins/factory-core/scripts"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT

if [ "${AWK_POSIX:-}" = 1 ]; then
  mkdir -p "$WORK/bin"; printf '#!/bin/sh\nexec gawk --posix "$@"\n' >"$WORK/bin/awk"; chmod +x "$WORK/bin/awk"
  export PATH="$WORK/bin:$PATH"; echo "(awk = gawk --posix)"
fi

pass=0; fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $*"; }
eq()  { if [ "$2" = "$3" ]; then ok; else bad "$1: expected [$3] got [$2]"; fi; }

j() { printf '%s' "$1" | awk -v want="$2" -f "$S/lib/json.awk"; }
jesc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

if [ $SECTION = lib ]; then
# ---------------------------------------------------------------- json.awk
eq "json string"  "$(j '{"a":{"b":"x\"y\\\\z"}}' a.b)" 'x"y\\z'
eq "json nested array" "$(j '{"a":[1,{"c":"d"}]}' a.1.c)" 'd'
eq "json number"  "$(j '{"n": 42, "t": true}' n)" '42'
eq "json key in string ignored" "$(j '{"content":"\"command\":\"rm -rf /\"","command":"ls"}' command)" 'ls'
eq "json unicode" "$(j '{"a":"\u0041\u00e9"}' a)" 'A?'
j '{"a":' a >/dev/null; eq "json malformed exit" "$?" 2
j '{"a":1}' b >/dev/null; eq "json missing exit" "$?" 1

# ---------------------------------------------------------------- flowmap.awk
cat >"$WORK/c1.yaml" <<'EOF'
project: demo
gates:
  build: { command: "./mvnw -B package -DskipTests", required: true }   # comment
  quoted: { command: 'echo ''hi''', required: false, requires: [docker, kubectl] }
  manual: { manual: true }
  none:   { command: null, required: true }

approvals:
  x: true
EOF
out="$(awk -v block=gates -v allowed="command,required,requires,manual,skip" -f "$S/lib/flowmap.awk" "$WORK/c1.yaml")"
eq "flowmap entries" "$(printf '%s\n' "$out" | awk -F'\t' '$2=="__entry__"{printf "%s ", $1}')" "build quoted manual none "
eq "flowmap command" "$(printf '%s\n' "$out" | awk -F'\t' '$1=="build" && $2=="command"{print $4}')" "./mvnw -B package -DskipTests"
eq "flowmap single-quote escape" "$(printf '%s\n' "$out" | awk -F'\t' '$1=="quoted" && $2=="command"{print $4}')" "echo 'hi'"
eq "flowmap list" "$(printf '%s\n' "$out" | awk -F'\t' '$1=="quoted" && $2=="requires"{print $3 ":" $4}' | tr '\037' ',')" "l:docker,kubectl"
eq "flowmap null" "$(printf '%s\n' "$out" | awk -F'\t' '$1=="none" && $2=="command"{print $3}')" "n"
printf 'gates:\n  a: { command: "x", colour: red }\n' >"$WORK/c2.yaml"
err="$(awk -v block=gates -v allowed="command,required" -f "$S/lib/flowmap.awk" "$WORK/c2.yaml" 2>&1 >/dev/null)"; rc=$?
eq "flowmap unknown key exit" "$rc" 3
case "$err" in *"config.yaml:2: unknown key 'colour'"*) ok ;; *) bad "flowmap unknown key message: $err" ;; esac
printf 'gates:\n  a:\n    command: x\n' >"$WORK/c3.yaml"
awk -v block=gates -f "$S/lib/flowmap.awk" "$WORK/c3.yaml" >/dev/null 2>&1; eq "flowmap block style rejected" "$?" 3

fi
if [ $SECTION = guard ]; then
# ---------------------------------------------------------------- guard.sh
PROJ="$WORK/my project"; mkdir -p "$PROJ/src"
guard() { # guard <tool> <field> <value> [cwd]
  local cwd="${4:-$PROJ}"
  printf '{"session_id":"t","cwd":"%s","hook_event_name":"PreToolUse","tool_name":"%s","tool_input":{"%s":"%s"}}' \
    "$(jesc "$cwd")" "$1" "$2" "$(jesc "$3")" | CLAUDE_PROJECT_DIR="$PROJ" FACTORY_GUARD_ALLOW_DIRS="$WORK/allowed-tmp" bash "$S/guard.sh" 2>"$GERR"
}
# Guard calls are independent and read-only, so they run in batches of 6. Each writes one result
# line ("ok" or the failure text); guard_results tallies them and checks that none got lost.
gn=0; mkdir -p "$WORK/guard"
expect() { # expect <wanted exit code> <guard args...>
  local want="$1"; shift; gn=$((gn + 1)); local id=$gn
  ( GERR="$WORK/guard/$id.err"; guard "$@"; rc=$?
    if [ $rc -eq "$want" ]; then echo ok; else echo "guard expected exit $want, got $rc: $* ($(cat "$GERR"))"; fi >"$WORK/guard/$id.res" ) &
  [ $((gn % 6)) -eq 0 ] && wait
}
expect_block() { expect 2 "$@"; }
expect_allow() { expect 0 "$@"; }
guard_results() {
  wait; local k r
  for ((k = 1; k <= gn; k++)); do
    r="$(cat "$WORK/guard/$k.res" 2>/dev/null)"; if [ "$r" = ok ]; then ok; else bad "${r:-guard check $k produced no result}"; fi
  done
}

# file tools
expect_allow Write file_path "$PROJ/src/App.java"
expect_allow Edit  file_path "src/App.java"
expect_allow Write file_path "$PROJ/.env.example"
expect_allow Read  file_path "/etc/hosts"
expect_allow Write file_path "$WORK/allowed-tmp/scratch.txt"
expect_block Write file_path "$PROJ/.env"
expect_block Edit  file_path "$PROJ/config/.env.production"
expect_block Read  file_path "$PROJ/.env"
expect_block Read  file_path "$HOME/.ssh/id_rsa"
expect_block Write file_path "$PROJ/certs/server.key"
expect_block Write file_path "$PROJ/src/main/resources/keystore.jks"
expect_block Write file_path "$PROJ/../outside.txt"
expect_block Write file_path "/etc/passwd"
expect_block NotebookEdit notebook_path "/elsewhere/x.ipynb"
expect_allow Read  file_path "$HOME/.ssh/id_rsa.pub"
# Windows-style paths (backslashes, drive letters, case-insensitive root)
winproj=""
if command -v cygpath >/dev/null 2>&1; then winproj="$(cygpath -w "$PROJ")"
elif [[ "$PROJ" =~ ^/([a-zA-Z])/(.*)$ ]]; then
  winproj="${BASH_REMATCH[1]^^}:\\$(printf '%s' "${BASH_REMATCH[2]}" | tr '/' '\\')"
fi
if [ -n "$winproj" ]; then
  expect_allow Write file_path "$winproj\\src\\Main.java"
  expect_block Write file_path "$winproj\\.env"
  expect_block Write file_path "C:\\Windows\\System32\\drivers\\etc\\hosts"
fi
# bash
expect_allow Bash command "./mvnw -B verify"
expect_allow Bash command "rm -rf target node_modules/.cache"
expect_allow Bash command "git status && git diff --stat"
expect_allow Bash command "npm test -- --watch=false > build/test.log 2>&1"
expect_allow Bash command "grep -r \"api.key\" src"
expect_allow Bash command "git push origin feature/x"
expect_allow Bash command "cat .env.example"
expect_allow Bash command "echo hi > /dev/null"
expect_block Bash command "rm -rf /"
expect_block Bash command "rm -rf ~"
expect_block Bash command "sudo rm -fr \$HOME"
expect_block Bash command "cd src && rm -rf .."
expect_block Bash command "rm -rf *"
expect_block Bash command "rm -r -f /c/"
expect_block Bash command "rm -rf /usr"
expect_block Bash command "rm -rf ../other-project"
expect_block Bash command "rm --no-preserve-root -rf /"
expect_block Bash command "git push --force origin main"
expect_block Bash command "git push -f"
expect_block Bash command "git push origin +main"
expect_block Bash command "mkfs.ext4 /dev/sdb1"
expect_block Bash command "dd if=/dev/zero of=/dev/sda bs=1M"
expect_block Bash command "psql -c \"DROP TABLE books;\""
expect_block Bash command "cat .env"
expect_block Bash command "cp config/.env.prod /tmp/x"
expect_block Bash command "docker run --env-file=.env app"
expect_block Bash command "echo SECRET=1 >> .env"
expect_block Bash command "echo x | tee -a /etc/hosts"
expect_block Bash command "echo x > ../../outside.txt"
expect_block Bash command ":(){ :|:& };:"
# powershell
expect_allow PowerShell command "Get-ChildItem src"
expect_block PowerShell command "Remove-Item -Recurse -Force C:\\"
expect_block PowerShell command "Set-Content -Path .env -Value x"
guard_results
# malformed input fails closed
printf 'not json' | bash "$S/guard.sh" 2>/dev/null; eq "guard malformed input blocks" "$?" 2

fi
if [ $SECTION = scan ]; then
# ---------------------------------------------------------------- secret-scan.sh
SC="$WORK/scan"; mkdir -p "$SC/src" "$SC/node_modules/x"
cat >"$SC/src/app.yml" <<'EOF'
spring:
  datasource:
    password: ${DB_PASSWORD:}
    url: jdbc:postgresql://localhost:5432/app
app:
  api-key: 9f8e7d6c5b4a39281706
EOF
cat >"$SC/src/Client.java" <<'EOF'
class Client {
  String passwordError = "Password must have 8 characters";
  String token = request.getHeader("Authorization");
  static final String API_TOKEN = "q9w8e7r6t5y4u3i2o1p0";
  String url = "postgres://admin:hunter2secret@db:5432/app";
  String ok = "postgres://admin:${DB_PASSWORD}@db/app";
}
EOF
printf 'aws = "AKIAIOSFODNN7EXAMPLE"\n' >"$SC/src/aws.py"
printf 'aws = "AKIAIOSFODNN7EXAMPLE" # factory:allow-secret\n' >"$SC/src/fixture.py"
printf 'token: "ghp_abcdefghijklmnopqrstuvwxyz0123456789"\n' >"$SC/node_modules/x/ignored.yml"
out="$(bash "$S/secret-scan.sh" "$SC" 2>/dev/null)"; rc=$?
eq "scan exit" "$rc" 1
eq "scan findings" "$(printf '%s\n' "$out" | sort | tr '\n' ' ')" "src/Client.java:4: secret-assignment src/Client.java:5: url-credentials src/app.yml:6: secret-assignment src/aws.py:1: aws-access-key-id "
case "$out" in *hunter2*|*q9w8e7*|*9f8e7d*) bad "scan leaked a secret value" ;; *) ok ;; esac
clean="$WORK/clean"; mkdir -p "$clean"; printf 'hello\n' >"$clean/a.txt"
bash "$S/secret-scan.sh" "$clean" >/dev/null 2>&1; eq "scan clean exit" "$?" 0
printf '# default is ${DB_PASSWORD:-devpassword} here\n' >"$clean/compose.yml"
bash "$S/secret-scan.sh" "$clean" >/dev/null 2>&1; eq "scan ignores shell defaults" "$?" 0
# a git-ignored run folder (reports) is still scanned
IG="$WORK/ign"; mkdir -p "$IG/.factory/runs/r1"; (cd "$IG" && git init -q && printf '.factory/runs/\n' >.gitignore)
printf 'db_password = "hunter2hunter2"\n' >"$IG/.factory/runs/r1/report.md" # factory:allow-secret
bash "$S/secret-scan.sh" "$IG/.factory/runs/r1" >/dev/null 2>&1; eq "scan ignored run folder" "$?" 1
red="$(printf 'Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.dozjgNryP4J3jVmNHl0w5N_XgL0n3I9PlFUP0THsR8U\npassword=SuperSecret123 ok\nplain line\n' | bash "$S/secret-scan.sh" --redact)" # factory:allow-secret
eq "redact" "$red" "Authorization: Bearer [REDACTED:jwt]
password=[REDACTED:secret] ok
plain line"

fi
if [ $SECTION = gates ]; then
# ---------------------------------------------------------------- run-gates.sh
G="$WORK/gate project"; mkdir -p "$G/.factory"
cat >"$G/.factory/config.yaml" <<'EOF'
project: g
gates:
  ok:        { command: "echo all good", required: true }
  broken:    { command: "echo boom >&2; exit 3", required: false }
  leaky:     { command: "echo password=SuperSecret123", required: false }
  docker:    { command: "docker build .", required: false, requires: [definitely-not-a-real-tool-xyz] }
  skipped:   { command: "true", skip: "no database in CI" }
  depscan:   { command: null, required: false }
  a11y:      { manual: true }
EOF
(cd "$G" && bash "$S/run-gates.sh" "$G/.factory/runs/r1" 2>/dev/null); rc=$?
eq "gates exit (only optional failure)" "$rc" 0
GJ="$G/.factory/runs/r1/gates.json"
st() { grep -o "\"name\": \"$1\", \"status\": \"[a-z_]*\"" "$GJ" | sed 's/.*"status": "//; s/"$//'; }
eq "gate ok"      "$(st ok)" passed
eq "gate broken"  "$(st broken)" failed
eq "gate docker"  "$(st docker)" skipped
eq "gate skipped" "$(st skipped)" skipped
eq "gate depscan" "$(st depscan)" not_configured
eq "gate a11y"    "$(st a11y)" manual_review
eq "gates result" "$(j "$(cat "$GJ")" result)" passed
eq "gates exit code recorded" "$(j "$(cat "$GJ")" gates.1.exit_code)" 3
eq "gates reason recorded" "$(j "$(cat "$GJ")" gates.3.reason)" "required tool not found on PATH: definitely-not-a-real-tool-xyz"
eq "gates summary" "$(j "$(cat "$GJ")" summary.failed)/$(j "$(cat "$GJ")" summary.skipped)/$(j "$(cat "$GJ")" summary.not_configured)/$(j "$(cat "$GJ")" summary.manual_review)" "1/2/1/1"
if grep -q SuperSecret123 "$G/.factory/runs/r1/gates.json" "$G/.factory/runs/r1/gate-logs/"*; then bad "gate output not redacted"; else ok; fi
(cd "$G" && bash "$S/run-gates.sh" "$G/.factory/runs/r2" ok unknown-gate 2>/dev/null)
eq "unknown gate" "$(j "$(cat "$G/.factory/runs/r2/gates.json")" gates.1.status)" not_configured
sed -i.bak 's/required: false }$/required: true }/' "$G/.factory/config.yaml"
(cd "$G" && bash "$S/run-gates.sh" "$G/.factory/runs/r3" broken 2>/dev/null); eq "required failure exit" "$?" 1
(cd "$G" && bash "$S/run-gates.sh" "$G/.factory/runs/r4" ok depscan 2>/dev/null); eq "required not_configured exit" "$?" 2
(cd "$WORK" && bash "$S/run-gates.sh" "$WORK/r5" 2>/dev/null); eq "missing config exit" "$?" 3

# --config: gates from a proposed file, without an approved .factory/config.yaml
mkdir -p "$WORK/newproj"; printf 'gates:\n  only: { command: "pwd > where.txt", required: true }\n' >"$WORK/proposed.yaml"
(cd "$WORK/newproj" && bash "$S/run-gates.sh" --config "$WORK/proposed.yaml" r1 2>/dev/null); eq "proposed config exit" "$?" 0
eq "proposed config recorded" "$(j "$(cat "$WORK/newproj/r1/gates.json")" config)" "$WORK/proposed.yaml"
[ -f "$WORK/newproj/where.txt" ] && ok || bad "proposed config: gate did not run from the project root"
(cd "$WORK/newproj" && bash "$S/run-gates.sh" --config 2>/dev/null); eq "proposed config usage error" "$?" 64

fi
if [ $SECTION = format ]; then
# ---------------------------------------------------------------- format.sh
F="$WORK/fmt"; mkdir -p "$F/.factory" "$F/web"
fmt() { printf '{"cwd":"%s","tool_name":"Edit","tool_input":{"file_path":"%s"}}' "$(jesc "$F")" "$(jesc "$1")" | CLAUDE_PROJECT_DIR="$F" bash "$S/format.sh" 2>/dev/null; }
fmt "$F/web/a.ts"; eq "format without config" "$?" 0
printf 'project: f\n' >"$F/.factory/config.yaml"
fmt "$F/web/a.ts"; eq "format without formatters" "$?" 0
printf 'formatters:\n  web: { match: "web/*.ts", command: "echo formatted {file} > fmt.out" }\n' >>"$F/.factory/config.yaml"
fmt "$F/web/a.ts"; eq "format runs" "$(cat "$F/fmt.out" 2>/dev/null)" "formatted web/a.ts"
rm -f "$F/fmt.out"; fmt "$F/other.java"; [ -f "$F/fmt.out" ] && bad "format ran for non-matching file" || ok
printf 'formatters:\n  web: { match: "*", command: "exit 9" }\n' >"$F/.factory/config.yaml"
fmt "$F/web/a.ts"; eq "format failure is non-blocking" "$?" 1

fi
echo "$SECTION: $pass passed, $fail failed"
[ $fail -eq 0 ]
