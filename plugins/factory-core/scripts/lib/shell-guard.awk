# shell-guard.awk: decide whether a Bash/PowerShell command must be blocked.
# Include paths.awk first. Inputs via ENVIRON:
#   FG_CMD   the command text      FG_SHELL  "bash" or "powershell"
#   FG_ROOT  project root          FG_CWD    working directory
#   FG_HOME  home directory        FG_TMP    "|"-separated temp dirs allowed for writes
# On block: prints the reason to stdout and exits 2. Otherwise exits 0.
# These are heuristics over command text (see docs/safety.md); permission rules
# and human checkpoints remain the primary control.

BEGIN {
  cmd = ENVIRON["FG_CMD"]; shell = ENVIRON["FG_SHELL"]
  home = ENVIRON["FG_HOME"]; cwd = ENVIRON["FG_CWD"]
  root = normpath(ENVIRON["FG_ROOT"], cwd, home)
  ntmp = split(ENVIRON["FG_TMP"], tmps, "|")
  lc = tolower(cmd)

  # 1. Catastrophic patterns, matched on the whole (lower-cased) command text.
  if (lc ~ /(^|[^a-z0-9_-])mkfs(\.[a-z0-9]+)?([ \t]|$)/) block("filesystem format (mkfs)")
  if (lc ~ /(^|[^a-z0-9_-])dd[ \t][^;&|]*of=\/dev\//) block("raw write to a device (dd of=/dev/...)")
  if (lc ~ />[ \t]*\/dev\/(sd|nvme|hd|disk)/) block("redirect onto a block device")
  if (lc ~ /(^|[^a-z0-9_-])(wipefs|shred)([ \t]|$)/) block("disk wipe tool (wipefs/shred)")
  if (lc ~ /:\(\)[ \t]*\{[ \t]*:[ \t]*\|[ \t]*:/) block("fork bomb")
  if (lc ~ /(^|[^a-z0-9_-])format(\.com)?[ \t]+[a-z]:/) block("drive format")
  if (lc ~ /--no-preserve-root/) block("rm --no-preserve-root")
  if (lc ~ /(^|[^a-z0-9_-])(chmod|chown)[ \t]+(-[a-z]*r[a-z]*[ \t]+)[^;&|]*[ \t](\/|~|\$home)([ \t;&|]|$)/) block("recursive chmod/chown on / or home")
  if (lc ~ /(drop|truncate)[ \t]+(database|schema|table)[ \t]/) block("destructive SQL (DROP/TRUNCATE) from the shell")
  if (lc ~ /(^|[^a-z0-9_-])git[ \t]+([^;&|]*[ \t])?push([ \t][^;&|]*)?[ \t](--force|--force-with-lease|-f|--mirror|--delete|-d)([ \t=]|$)/) block("force/destructive git push")
  if (lc ~ /(^|[^a-z0-9_-])git[ \t]+([^;&|]*[ \t])?push[ \t][^;&|]*[ \t]\+[^ \t;&|]/) block("force git push (+refspec)")

  # 2. Token-level checks on each simple command.
  n = splitcmds(cmd, parts)
  for (i = 1; i <= n; i++) simple(parts[i])
  exit 0
}

function block(reason) { print reason; exit 2 }

# Split on ; & | && || and newlines (outside quotes).
function splitcmds(c, out,   k, j, ch, q, cur) {
  k = 0; cur = ""; q = ""
  for (j = 1; j <= length(c); j++) {
    ch = substr(c, j, 1)
    if (q != "") { if (ch == q) q = ""; cur = cur ch; continue }
    if (ch == "\"" || ch == "'") { q = ch; cur = cur ch; continue }
    if (ch == ";" || ch == "&" || ch == "|" || ch == "\n") { if (cur ~ /[^ \t]/) out[++k] = cur; cur = ""; continue }
    cur = cur ch
  }
  if (cur ~ /[^ \t]/) out[++k] = cur
  return k
}

# Tokenise on whitespace and redirection operators; quotes removed.
function tokens(c, t,   k, j, ch, q, cur) {
  k = 0; cur = ""; q = ""
  for (j = 1; j <= length(c); j++) {
    ch = substr(c, j, 1)
    if (q != "") { if (ch == q) q = ""; else cur = cur ch; continue }
    if (ch == "\"" || ch == "'") { q = ch; continue }
    if (ch == " " || ch == "\t" || ch == "(" || ch == ")") { if (cur != "") t[++k] = cur; cur = ""; continue }
    if (ch == ">" || ch == "<") {
      if (cur != "" && cur !~ /^[0-9]$/) t[++k] = cur
      cur = ""
      if (ch == ">" && substr(c, j + 1, 1) == ">") j++
      if (ch == ">" && substr(c, j + 1, 1) == "&") { j++; continue }
      t[++k] = ch
      continue
    }
    cur = cur ch
  }
  if (cur != "") t[++k] = cur
  return k
}

function simple(c,   t, k, j, first, w, recursive, target, b, p) {
  delete t
  k = tokens(c, t)
  if (k == 0) return
  j = 1
  while (j <= k && (t[j] == "sudo" || t[j] == "env" || t[j] == "command" || t[j] == "exec" || t[j] ~ /^[A-Za-z_][A-Za-z0-9_]*=/)) j++
  first = tolower(t[j])

  # Secret files named anywhere in the command (cat .env, cp .env x, docker --env-file .env ...).
  for (w = j; w <= k; w++) {
    b = t[w]; sub(/^.*=/, "", b); b = basename(fixslash(b))
    if (b != "" && secretmention(b)) block("command touches a secret file (" b "); ask the user to do this themselves")
  }

  # Redirect / tee / Set-Content / Out-File targets: no secret files, nothing outside the project.
  for (w = j; w <= k; w++) {
    target = ""
    if (t[w] == ">" && w < k) target = t[w + 1]
    else if (tolower(t[w]) == "tee") { p = w + 1; while (p <= k && t[p] ~ /^-/) p++; if (p <= k) target = t[p] }
    else if (shell == "powershell" && tolower(t[w]) ~ /^(set-content|add-content|out-file)$/) {
      p = w + 1; while (p <= k && t[p] ~ /^-/) { if (tolower(t[p]) ~ /^-(path|filepath|literalpath)$/) { p++; break } p++ }
      if (p <= k) target = t[p]
    }
    if (target != "") checkwrite(target)
  }

  # rm / Remove-Item with recursion against root, home, cwd, parent or wildcard.
  if (first == "rm" || first == "rmdir" || first == "rd" || first == "remove-item" || first == "del" || first == "ri") {
    recursive = 0
    for (w = j + 1; w <= k; w++) {
      if (t[w] ~ /^--recursive$/ || t[w] ~ /^-[A-Za-z]*[rR][A-Za-z]*$/ && first ~ /^(rm|rmdir)$/) recursive = 1
      if (tolower(t[w]) ~ /^(-recurse|\/s)$/) recursive = 1
    }
    for (w = j + 1; w <= k; w++) {
      if (t[w] ~ /^-/ || t[w] ~ /^\/[a-z]$/ && first ~ /^(rd|del)$/) continue
      if (dangerous(t[w])) block("recursive delete of a root, home, current or parent directory (" t[w] ")")
      if (recursive) {
        p = normpath(t[w], cwd, home)
        if (!under(p, root) && !isTmp(p)) block("recursive delete outside the project root (" t[w] ")")
      }
    }
  }
}

function dangerous(a,   l) {
  l = tolower(a)
  if (l ~ /^(\/|\/\*|~|~\/|~\/\*|\.|\.\/|\.\/\*|\.\.|\.\.\/|\.\.\/\*|\*|\$home|\$home\/|\$\{home\}|\$env:userprofile|\$env:homepath)$/) return 1
  if (l ~ /^[a-z]:[\\\/]?\*?$/) return 1
  if (l ~ /^\/[a-z]\/?$/) return 1
  if (l ~ /^\/[^\/]+\/?$/ && l !~ /^\/tmp\/?$/) return 1
  return 0
}

function checkwrite(target,   p, b) {
  if (target ~ /^\/dev\/(null|stdout|stderr|tty)$/ || target ~ /^&/ || tolower(target) == "$null" || tolower(target) == "nul") return
  b = basename(fixslash(target))
  if (secretname(b)) block("write to a secret file (" b ")")
  p = normpath(target, cwd, home)
  if (!under(p, root) && !isTmp(p)) block("write outside the project root (" target ")")
}

function isTmp(p,   i) {
  for (i = 1; i <= ntmp; i++) if (tmps[i] != "" && under(p, normpath(tmps[i], cwd, home))) return 1
  return 0
}
