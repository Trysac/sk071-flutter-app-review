#!/bin/sh
# Lite scanner for the Flutter review skill. Plain text analysis only; the code is never executed.
# Usage: scan.sh <file.dart|directory>
# Prints findings as file:line: RULE message. Exit 0 no findings, 1 findings, 2 usage error.
if [ "$#" -ne 1 ]; then
  echo "usage: scan.sh <file.dart|directory>" >&2
  exit 2
fi
target=$1
here=$(dirname "$0")
if [ -d "$target" ]; then
  files=$(find "$target" -type f -name '*.dart' | sort)
elif [ -f "$target" ]; then
  case "$target" in
    *.dart) files=$target ;;
    *)
      echo "scan.sh: not a .dart file" >&2
      exit 2
      ;;
  esac
else
  echo "scan.sh: path not found" >&2
  exit 2
fi
if [ -z "$files" ]; then
  echo "scan.sh: no .dart files found" >&2
  exit 2
fi
status=0
for file in $files; do
  if ! awk -f "$here/review.awk" "$file"; then
    status=1
  fi
done
exit $status
