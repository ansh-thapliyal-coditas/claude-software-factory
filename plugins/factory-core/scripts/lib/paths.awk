# paths.awk: path helpers shared by guard scripts. Include with -f before the main program.
# Values come from ENVIRON (never -v) so Windows backslashes are not treated as escapes.

# Normalise a path: backslashes -> '/', MSYS '/c/x' -> 'c:/x', '~' -> home,
# relative -> joined with base, '.' and '..' collapsed, Windows drive lower-cased.
function normpath(p, base, home,   abs, drive, n, seg, k, i, s, out, r) {
  p = fixslash(p); base = fixslash(base); home = fixslash(home)
  if (p == "~") p = home
  else if (substr(p, 1, 2) == "~/") p = home substr(p, 2)
  if (substr(p, 1, 1) == "/" || p ~ /^[A-Za-z]:\//) abs = p
  else abs = base "/" p
  drive = ""
  if (abs ~ /^[A-Za-z]:/) { drive = tolower(substr(abs, 1, 2)); abs = substr(abs, 3) }
  n = split(abs, seg, "/"); k = 0
  for (i = 1; i <= n; i++) {
    s = seg[i]
    if (s == "" || s == ".") continue
    if (s == "..") { if (k > 0) k--; continue }
    out[++k] = s
  }
  r = ""
  for (i = 1; i <= k; i++) r = r "/" out[i]
  if (r == "") r = "/"
  return drive r
}

function fixslash(p) {
  gsub(/\\/, "/", p)
  if (p ~ /^\/[A-Za-z]\// || p ~ /^\/[A-Za-z]$/) p = substr(p, 2, 1) ":" substr(p, 3)
  return p
}

# True when `p` equals `root` or is inside it. Case-insensitive for Windows drive paths.
function under(p, root) {
  if (p ~ /^[a-z]:/ || root ~ /^[a-z]:/) { p = tolower(p); root = tolower(root) }
  if (root == "/") return 1
  return (p == root || substr(p, 1, length(root) + 1) == root "/")
}

function basename(p,   n, a) { n = split(p, a, "/"); return a[n] }

# Files whose contents are secrets. Used for Read/Write/Edit targets.
function secretname(b) {
  b = tolower(b)
  if (b ~ /\.pub$/ || b ~ /\.(example|sample|template|dist|tmpl)$/) return 0
  if (b == ".env" || b ~ /^\.env\./) return 1
  if (b ~ /\.(pem|key|p12|pfx|jks|keystore|truststore|tfvars)$/) return 1
  if (b ~ /^id_(rsa|dsa|ecdsa|ed25519)/) return 1
  if (b == ".netrc" || b == "_netrc" || b == ".pgpass") return 1
  if (b ~ /^credentials(\.(json|ya?ml|xml|properties))?$/ || b ~ /\.credentials$/) return 1
  if (b ~ /^secrets?\.(json|ya?ml|properties)$/ || b ~ /^client_secret.*\.json$/) return 1
  return 0
}

# Narrower set used when a file name merely appears in a shell command
# (excludes *.key, which collides with ordinary words such as "api.key").
function secretmention(b) {
  b = tolower(b)
  if (b ~ /\.key$/) return 0
  return secretname(b)
}
