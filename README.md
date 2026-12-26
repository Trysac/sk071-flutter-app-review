# trysac_flutter_app_review

Deterministic review of Flutter code from the command line: lazy lists, controller disposal, async context safety, Semantics and `setState` scope. It uses its own tokenizer, never runs Flutter or your code, uses no network and reads no environment variables.

## Install

Requires Dart 3.14 or newer. From a clone of the repository:

```
dart pub get
dart run lib/flutter_review_cli.dart --help
```

The command is `flutter-review check <path>`; its entry point is `lib/flutter_review_cli.dart`. The `skill/flutter-app-review/` folder holds the Lite agent skill, which works without Dart.

## Use it in an agent

To use it in an agent, copy the folder `skill/flutter-app-review/` to where it looks for skills (Claude Code: `~/.claude/skills/`), start a new session and ask for the task ("Review this widget.") or call `/flutter-app-review`.

## Usage

Given `home.dart`:

```dart
Widget build(BuildContext context) {
  return Column(children: [
    IconButton(icon: Icon(Icons.add), onPressed: add),
  ]);
}
```

Run:

```
dart run lib/flutter_review_cli.dart check home.dart --format md
```

Output:

```
# flutter-review report

Findings: 1 (error: 0, warning: 1, info: 0)

- **SK071-R06** [warning] `home.dart:3` IconButton has no tooltip; add a tooltip so screen readers can announce the action.
```

Options: `--format json|md` (default `json`) and `--min-severity error|warning|info`. Rules SK071-R01 to SK071-R08 are described in `docs/rules.md`; commands and flags in `docs/usage.md`.

As a library:

```dart
import 'package:trysac_flutter_app_review/trysac_flutter_app_review.dart';

final findings = analyzeSource('IconButton(onPressed: f)', file: 'home.dart');
```

## Exit codes

- `0`: no findings.
- `1`: findings.
- `2`: usage error (unknown option, missing path, path that is not a `.dart` file or directory).

## License

MIT.
