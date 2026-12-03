# Lite review scanner for rules R01, R03, R04 and R06. Text analysis only; the code is never executed.
function clean(line) {
  gsub(/"[^"]*"/, "\"\"", line)
  gsub(/'[^']*'/, "''", line)
  sub(/\/\/.*$/, "", line)
  return line
}
function report(lineno, rule, msg) {
  print FILENAME ":" lineno ": " rule " " msg
  found = 1
}
function gather(start, col,   i, j, n, depth, out, ch, first) {
  depth = 0
  out = ""
  for (i = start; i <= NR && i < start + 300; i++) {
    n = length(text[i])
    first = (i == start) ? col : 1
    for (j = first; j <= n; j++) {
      ch = substr(text[i], j, 1)
      out = out ch
      if (ch == "(") {
        depth++
      } else if (ch == ")") {
        depth--
        if (depth == 0) {
          return out
        }
      }
    }
    out = out " "
  }
  return out
}
function called(name, method,   k) {
  for (k = 1; k <= NR; k++) {
    if (index(text[k], name "." method "(") > 0 || index(text[k], name "?." method "(") > 0) {
      return 1
    }
  }
  return 0
}
function lastword(s,   parts, n) {
  sub(/[ ]*(=|;)$/, "", s)
  n = split(s, parts, /[ ]+/)
  return parts[n]
}
function firstword(s,   parts) {
  split(s, parts, /[ <?]+/)
  return parts[1]
}
BEGIN { found = 0 }
{ text[NR] = clean($0) }
END {
  dn = 0
  for (i = 1; i <= NR; i++) {
    line = text[i]
    if (match(line, /(^|[^A-Za-z0-9_])ListView[ ]*\(/)) {
      call = gather(i, RSTART + RLENGTH - 1)
      if (call ~ /children[ ]*:/ && call ~ /\.map[ ]*\(|List\.generate[ ]*\(|for[ ]*\(|\.\.\./) {
        report(i, "SK071-R01", "ListView(children: ...) builds every generated item up front; use ListView.builder with itemCount and itemBuilder.")
      }
    }
    if (match(line, /(^|[^A-Za-z0-9_])IconButton(\.[A-Za-z]+)?[ ]*\(/)) {
      call = gather(i, RSTART + RLENGTH - 1)
      if (call !~ /tooltip[ ]*:/) {
        report(i, "SK071-R06", "IconButton has no tooltip; add a tooltip so screen readers can announce the action.")
      }
    }
    if (match(line, /(^|[^A-Za-z0-9_])Image(\.(asset|network|file|memory))?[ ]*\(/)) {
      call = gather(i, RSTART + RLENGTH - 1)
      if (call !~ /semanticLabel[ ]*:/ && call !~ /excludeFromSemantics[ ]*:/) {
        report(i, "SK071-R06", "Image has no semanticLabel or excludeFromSemantics; add a semanticLabel, or excludeFromSemantics: true when decorative.")
      }
    }
    if (match(line, /(TextEditingController|AnimationController|FocusNode)\??[ ]+[A-Za-z_][A-Za-z0-9_]*[ ]*(=|;)/)) {
      dn++
      decl = substr(line, RSTART, RLENGTH)
      dkind[dn] = "R03"
      dline[dn] = i
      dname[dn] = lastword(decl)
      dtype[dn] = firstword(decl)
    } else if (match(line, /StreamSubscription(<[^;=]*>)?\??[ ]+[A-Za-z_][A-Za-z0-9_]*[ ]*(=|;)/)) {
      dn++
      decl = substr(line, RSTART, RLENGTH)
      dkind[dn] = "R04"
      dline[dn] = i
      dname[dn] = lastword(decl)
      dtype[dn] = "StreamSubscription"
    }
  }
  for (k = 1; k <= dn; k++) {
    if (dkind[k] == "R03" && !called(dname[k], "dispose")) {
      report(dline[k], "SK071-R03", dtype[k] " " dname[k] " is never disposed; call " dname[k] ".dispose() in dispose() before super.dispose().")
    }
    if (dkind[k] == "R04" && !called(dname[k], "cancel")) {
      report(dline[k], "SK071-R04", "StreamSubscription " dname[k] " is never cancelled; call " dname[k] ".cancel() in dispose().")
    }
  }
  exit found
}
