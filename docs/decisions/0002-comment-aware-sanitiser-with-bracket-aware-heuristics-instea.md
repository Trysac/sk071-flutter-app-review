# Comment-aware sanitiser with bracket-aware heuristics instead of a full Dart parser

Status: accepted (generated, pending human review)

## Context

The reviewer must be deterministic, offline and independent of the official Dart analyzer, and it must analyse Flutter code without running it. A full parser would be large and a plain regex over raw text would fire on comments and strings. An earlier attempt also skipped every use of context inside any closure that declared a context parameter, which hid real bugs. The allowed paths also do not include bin/, so the executable cannot live there.

## Decision

Blank out comments and string literals first, keeping offsets and line breaks, then run the rules as regular expressions plus bracket matching: enclosing-call lookup for nested scrolls and Semantics, class-body matching for State classes, and per-await function-body scanning for BuildContext. R05 ignores a context use only when the use sits inside a closure that declares its own context parameter, so an async closure inside a builder is still checked. The CLI entry point is lib/flutter_review_cli.dart, run with dart run, and the Lite awk scanner covers a subset of the rules and is tested against the same fixtures.

## Consequences

Fast, dependency-free and byte-stable output, with documented heuristic limits (helper-based dispose, expression-bodied closures, labels supplied by wrappers). The executable is invoked as dart run lib/flutter_review_cli.dart instead of dart run trysac_flutter_app_review until a human adds a bin/ entry. The Lite awk scanner can drift from the Dart rules, which the shared fixtures catch.
