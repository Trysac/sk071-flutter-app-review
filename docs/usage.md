# Usage

```
dart run lib/flutter_review_cli.dart check <path> [--format json|md] [--min-severity error|warning|info]
```

The entry point is `lib/flutter_review_cli.dart` (run it with `dart run` from the package root).

## Arguments

- `<path>`: one `.dart` file or a directory. Directories are walked recursively in sorted order; hidden folders and `build` folders are skipped.
- `--format json|md`: output format, default `json`. `--format=md` is also accepted.
- `--min-severity error|warning|info`: least severe level reported, default `info`.
- `--help`: print the usage and exit 0.

## Output

JSON has `tool`, `version`, `summary` (`total`, `error`, `warning`, `info`) and `findings` (`rule`, `severity`, `file`, `line`, `message`). Markdown has a heading, a count line and one bullet per finding. Output is deterministic: the same input gives the same bytes.

## Limits

Files larger than 2,000,000 characters and directories with more than 5000 `.dart` files are rejected with exit 2. The tool reads no environment variables and uses no network.

## Exit codes

- 0: no findings.
- 1: at least one finding at or above `--min-severity`.
- 2: usage error (unknown option, missing path, path that is not a `.dart` file or directory, size limit).

## Library

`analyzeSource(String source, {String file})` returns the sorted findings of one source text; `runCli` runs the full command line.
