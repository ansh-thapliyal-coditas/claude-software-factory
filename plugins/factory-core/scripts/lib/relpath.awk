# relpath.awk: print FG_PATH relative to FG_ROOT (include paths.awk first); exit 1 if outside.
BEGIN {
  p = normpath(ENVIRON["FG_PATH"], ENVIRON["FG_CWD"], ENVIRON["FG_HOME"])
  r = normpath(ENVIRON["FG_ROOT"], ENVIRON["FG_CWD"], ENVIRON["FG_HOME"])
  if (!under(p, r) || p == r) exit 1
  print substr(p, length(r) + 2)
}
