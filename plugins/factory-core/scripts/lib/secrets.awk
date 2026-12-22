# secrets.awk: detect or redact secrets. Never prints a secret value.
#
# Scan mode (default):   awk -v mode=scan -v list=<file-of-paths> -v base=<dir> -f secrets.awk
#   prints "<relative-path>:<line>: <rule>" per finding; exit 1 if any finding, else 0.
# Redact mode:            awk -v mode=redact -f secrets.awk < in > out
#   copies stdin to stdout with each secret replaced by [REDACTED:<rule>].
#
# Lines containing the marker "factory:allow-secret" are ignored (for test fixtures).
# Portable: no regex intervals (patterns are built with rep()).

BEGIN {
  AN = "[A-Za-z0-9]"; B64 = "[A-Za-z0-9_-]"
  add("private-key", "-----BEGIN [A-Z ]*PRIVATE KEY-----")
  add("aws-access-key-id", "(AKIA|ASIA)" rep("[0-9A-Z]", 16))
  add("github-token", "gh[pousr]_" rep(AN, 36) AN "*")
  add("github-pat", "github_pat_" rep("[A-Za-z0-9_]", 22) "[A-Za-z0-9_]*")
  add("slack-token", "xox[abprs]-" rep("[A-Za-z0-9-]", 10) "[A-Za-z0-9-]*")
  add("jwt", "eyJ" rep(B64, 10) B64 "*\\.eyJ" rep(B64, 10) B64 "*\\." rep(B64, 10) B64 "*")
  add("google-api-key", "AIza" rep("[0-9A-Za-z_-]", 35))
  add("stripe-live-key", "[rs]k_live_" rep(AN, 16) AN "*")
  add("llm-api-key", "sk-(ant-|proj-)?" rep("[A-Za-z0-9_-]", 32) "[A-Za-z0-9_-]*")
  add("url-credentials", "[A-Za-z][A-Za-z0-9+.-]*://[^/:@ \t\"'<>]+:[^/@ \t\"'<>]+@")
  KEYRE = "(pass(word|wd)?|pwd|secret|token|api[_-]?key|apikey|access[_-]?key|private[_-]?key|client[_-]?secret|credentials?)[a-z0-9_.-]*[\"']?[ \t]*(:|=)[ \t]*"

  if (mode == "redact") {
    while ((getline line) > 0) print redact(line)
    exit 0
  }
  found = 0
  while ((getline f < list) > 0) {
    if (f == "") continue
    cfg = (tolower(f) ~ /(\.ya?ml|\.properties|\.env[^\/]*|\.conf|\.ini|\.toml|\.cfg|\.npmrc|dockerfile)$/)
    rel = f
    if (base != "" && substr(f, 1, length(base) + 1) == base "/") rel = substr(f, length(base) + 2)
    ln = 0
    while ((getline line < f) > 0) {
      ln++
      if (index(line, "factory:allow-secret")) continue
      for (i = 1; i <= nr; i++) if (hit(line, i)) { print rel ":" ln ": " rname[i]; found++ }
      if (assign(line, cfg)) { print rel ":" ln ": secret-assignment"; found++ }
    }
    close(f)
  }
  exit (found > 0) ? 1 : 0
}

function add(name, re) { nr++; rname[nr] = name; rre[nr] = re }
function rep(c, n,   r) { r = ""; while (n-- > 0) r = r c; return r }

# Pattern hit, with the placeholder exception for url-credentials.
function hit(line, i,   m, pw) {
  if (!match(line, rre[i])) return 0
  if (rname[i] != "url-credentials") return 1
  m = substr(line, RSTART, RLENGTH); sub(/^[^:]*:\/\/[^:]*:/, "", m); sub(/@$/, "", m)
  return !placeholder(m)
}

# key: "literal" (any file) or key: literal (config files / redact mode); literal >= 8 chars.
function assign(line, cfg,   l, rest, q, v, e) {
  l = tolower(line)
  if (!match(l, KEYRE)) return 0
  rest = substr(line, RSTART + RLENGTH)
  q = substr(rest, 1, 1)
  if (q == "\"" || q == "'") {
    e = index(substr(rest, 2), q); if (e == 0) return 0
    v = substr(rest, 2, e - 1)
  } else {
    if (!cfg) return 0
    v = rest; sub(/[ \t,;#].*$/, "", v)
    # ${DB_PASSWORD:-local}: a shell default, not an assignment (redact mode still hides it)
    if (mode != "redact" && v ~ /^-[^}]*}/) return 0
  }
  ASSIGN_START = RSTART + RLENGTH + ((q == "\"" || q == "'") ? 1 : 0)
  ASSIGN_LEN = length(v)
  return (length(v) >= 8 && !placeholder(v) && v !~ /[ (]/)
}

function placeholder(v,   l) {
  l = tolower(v)
  if (l ~ /^(\$|%|<|\{\{|#\{|@)/) return 1
  if (l ~ /(example|changeme|change-me|change_me|placeholder|your[_-]|xxxx|\*\*\*\*|redacted)/) return 1
  return 0
}

function redact(line,   i, guard, out) {
  for (i = 1; i <= nr; i++) {
    guard = 0
    while (hit(line, i) && guard++ < 50)
      line = substr(line, 1, RSTART - 1) "[REDACTED:" rname[i] "]" substr(line, RSTART + RLENGTH)
  }
  guard = 0
  while (assign(line, 1) && guard++ < 20)
    line = substr(line, 1, ASSIGN_START - 1) "[REDACTED:secret]" substr(line, ASSIGN_START + ASSIGN_LEN)
  return line
}
