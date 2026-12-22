# json.awk: print one value from a JSON document read on stdin.
#
#   awk -v want="tool_input.command" -f json.awk < input.json
#
# `want` is a dotted path; array elements are addressed by index (e.g. a.0.b).
# Strings are decoded (\n, \t, \", \\, \uXXXX for printable ASCII); other scalars
# (numbers, true, false, null) are printed raw. Objects/arrays are not printed.
# Exit status: 0 found, 1 not found, 2 malformed JSON.
# Portable: POSIX awk (gawk, mawk, BSD awk). No regex intervals, no gawk extensions.

{ s = s $0 "\n" }

END {
  n = length(s); pos = 1; found = 0; bad = 0
  value("")
  if (bad) exit 2
  if (found) { printf "%s", result; exit 0 }
  exit 1
}

function ws() { while (pos <= n && index(" \t\r\n", substr(s, pos, 1)) > 0) pos++ }

function value(path,   c, k, i, start, v, child) {
  if (bad) return
  ws(); c = substr(s, pos, 1)
  if (c == "{") {
    pos++; ws()
    if (substr(s, pos, 1) == "}") { pos++; return }
    while (!bad) {
      ws()
      if (substr(s, pos, 1) != "\"") { bad = 1; return }
      k = str(1)
      ws()
      if (substr(s, pos, 1) != ":") { bad = 1; return }
      pos++
      child = (path == "") ? k : path "." k
      value(child)
      ws(); c = substr(s, pos, 1); pos++
      if (c == "}") return
      if (c != ",") { bad = 1; return }
    }
  } else if (c == "[") {
    pos++; ws()
    if (substr(s, pos, 1) == "]") { pos++; return }
    i = 0
    while (!bad) {
      child = (path == "") ? i : path "." i
      value(child); i++
      ws(); c = substr(s, pos, 1); pos++
      if (c == "]") return
      if (c != ",") { bad = 1; return }
    }
  } else if (c == "\"") {
    v = str(path == want)
    if (path == want) { found = 1; result = v }
  } else {
    start = pos
    while (pos <= n && index(",}] \t\r\n", substr(s, pos, 1)) == 0) pos++
    if (pos == start) { bad = 1; return }
    if (path == want) { found = 1; result = substr(s, start, pos - start) }
  }
}

# Parse a string starting at the opening quote. Builds the decoded value only
# when `decode` is true (keys and the wanted value); otherwise just skips it.
function str(decode,   out, c, h) {
  pos++
  out = ""
  while (pos <= n) {
    c = substr(s, pos, 1)
    if (c == "\"") { pos++; return out }
    if (c == "\\") {
      pos++; c = substr(s, pos, 1)
      if (decode) {
        if (c == "n") out = out "\n"
        else if (c == "t") out = out "\t"
        else if (c == "r") out = out "\r"
        else if (c == "b" || c == "f") out = out " "
        else if (c == "u") { h = substr(s, pos + 1, 4); out = out uchr(h) }
        else out = out c
      }
      if (c == "u") pos += 4
      pos++
      continue
    }
    if (decode) out = out c
    pos++
  }
  bad = 1
  return out
}

function uchr(h,   d, i, ch) {
  d = 0; h = tolower(h)
  for (i = 1; i <= 4; i++) {
    ch = index("0123456789abcdef", substr(h, i, 1))
    if (ch == 0) return "?"
    d = d * 16 + ch - 1
  }
  if (d == 9) return "\t"
  if (d == 10) return "\n"
  if (d >= 32 && d < 127) return sprintf("%c", d)
  return "?"
}
