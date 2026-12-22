# path-guard.awk: decide whether a file tool call (Read/Write/Edit/...) must be blocked.
# Include paths.awk first. Inputs via ENVIRON:
#   FG_PATH  target path   FG_TOOL  tool name   FG_ROOT project root
#   FG_CWD   cwd           FG_HOME  home        FG_TMP  "|"-separated dirs allowed for writes
# On block: prints the reason and exits 2. Otherwise exits 0.
BEGIN {
  home = ENVIRON["FG_HOME"]; cwd = ENVIRON["FG_CWD"]; tool = ENVIRON["FG_TOOL"]
  p = normpath(ENVIRON["FG_PATH"], cwd, home)
  root = normpath(ENVIRON["FG_ROOT"], cwd, home)
  b = basename(p)
  if (secretname(b)) { print tool " on a secret file (" b "); ask the user to handle secrets themselves"; exit 2 }
  if (tool == "Read") exit 0
  if (under(p, root)) exit 0
  n = split(ENVIRON["FG_TMP"], t, "|")
  for (i = 1; i <= n; i++) if (t[i] != "" && under(p, normpath(t[i], cwd, home))) exit 0
  print tool " outside the project root (" p ")"
  exit 2
}
