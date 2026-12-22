# flowmap.awk: parse one block of one-line flow mappings from .factory/config.yaml.
#
#   awk -v block=gates -v allowed="command,required,requires,manual,skip" -f flowmap.awk config.yaml
#
# Accepted shape (the restricted YAML subset documented in docs/configuration.md):
#
#   gates:
#     api-build: { command: "make build", required: true }
#     api-image: { command: "docker build .", required: false, requires: [docker] }  # comment ok
#
# Output: one record per key, tab-separated:  <entry> TAB <key> TAB <type> TAB <value>
#   type: s=string  b=boolean  n=null  l=list (items separated by \037)
# plus one "<entry> TAB __entry__ TAB - TAB -" record per entry, in file order.
# Errors go to stderr as "config.yaml:<line>: <message>"; exit status 3.
# A missing block prints nothing and exits 0.

BEGIN {
  inblock = 0; ended = 0; err = 0; SEP = "\037"
  nallowed = split(allowed, al, ",")
  for (i = 1; i <= nallowed; i++) okkey[al[i]] = 1
}

{
  line = $0; sub(/\r$/, "", line)
  if (ended) next
  if (!inblock) {
    if (line ~ ("^" block ":[ \t]*(#.*)?$")) inblock = 1
    else if (line ~ ("^" block ":")) fail(NR, "'" block ":' must be followed by indented one-line entries")
    next
  }
  if (line ~ /^[ \t]*(#.*)?$/) next
  if (line !~ /^[ \t]/) { ended = 1; next }
  entry(line, NR)
}

END { if (err) exit 3 }

function fail(ln, msg) { printf "config.yaml:%d: %s\n", ln, msg > "/dev/stderr"; err = 1 }

function entry(line, ln,   name, p, c, key, t, v, items, nitems) {
  if (!match(line, /^[ \t]+[A-Za-z0-9_.-]+:/)) { fail(ln, "expected '  <name>: { key: value, ... }'"); return }
  name = substr(line, RSTART, RLENGTH - 1); gsub(/^[ \t]+/, "", name)
  if (name in seen) { fail(ln, "duplicate entry '" name "'"); return }
  seen[name] = 1
  L = line; P = RSTART + RLENGTH; N = length(L)
  skipws()
  if (substr(L, P, 1) != "{") { fail(ln, "entry '" name "' must be a one-line flow mapping { ... }"); return }
  P++
  print name "\t__entry__\t-\t-"
  skipws()
  if (substr(L, P, 1) == "}") { P++; return tail(ln) }
  while (1) {
    skipws()
    if (!match(substr(L, P), /^[A-Za-z_][A-Za-z0-9_-]*/)) { fail(ln, "expected a key in '" name "'"); return }
    key = substr(L, P, RLENGTH); P += RLENGTH
    if (nallowed > 0 && !(key in okkey)) { fail(ln, "unknown key '" key "' in '" name "' (allowed: " allowed ")"); return }
    skipws()
    if (substr(L, P, 1) != ":") { fail(ln, "expected ':' after '" key "'"); return }
    P++; skipws()
    c = substr(L, P, 1)
    if (c == "[") {
      P++; items = ""; nitems = 0
      skipws()
      if (substr(L, P, 1) == "]") P++
      else while (1) {
        skipws(); v = scalar(ln)
        if (err) return
        items = (nitems++ ? items SEP : "") VAL
        skipws(); c = substr(L, P, 1); P++
        if (c == "]") break
        if (c != ",") { fail(ln, "expected ',' or ']' in list for '" key "'"); return }
      }
      print name "\t" key "\tl\t" items
    } else if (c == "{") {
      fail(ln, "nested mappings are not supported ('" key "')"); return
    } else {
      scalar(ln)
      if (err) return
      print name "\t" key "\t" TYP "\t" VAL
    }
    skipws(); c = substr(L, P, 1); P++
    if (c == "}") return tail(ln)
    if (c != ",") { fail(ln, "expected ',' or '}' after value of '" key "'"); return }
  }
}

function tail(ln,   rest) {
  rest = substr(L, P)
  if (rest !~ /^[ \t]*(#.*)?$/) fail(ln, "unexpected text after '}'")
}

function skipws() { while (P <= N && index(" \t", substr(L, P, 1)) > 0) P++ }

# Parses a scalar at P into VAL/TYP. Quoted strings may contain any character.
function scalar(ln,   q, c, out, start, raw) {
  q = substr(L, P, 1)
  if (q == "\"" || q == "'") {
    P++; out = ""
    while (P <= N) {
      c = substr(L, P, 1)
      if (q == "\"" && c == "\\") { P++; c = substr(L, P, 1); out = out c; P++; continue }
      if (c == q) {
        if (q == "'" && substr(L, P + 1, 1) == "'") { out = out "'"; P += 2; continue }
        P++; VAL = out; TYP = "s"; return
      }
      out = out c; P++
    }
    fail(ln, "unterminated quoted string"); return
  }
  start = P
  while (P <= N && index(",}]#", substr(L, P, 1)) == 0) P++
  raw = substr(L, start, P - start); gsub(/^[ \t]+|[ \t]+$/, "", raw)
  if (raw == "") { fail(ln, "missing value"); return }
  if (raw == "null" || raw == "~") { VAL = ""; TYP = "n"; return }
  if (raw == "true" || raw == "false") { VAL = raw; TYP = "b"; return }
  VAL = raw; TYP = "s"
}
