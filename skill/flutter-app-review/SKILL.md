---
name: flutter-app-review
description: "Review Flutter code: widget composition, setState scope, lazy lists, controller disposal, async context safety and Semantics. Use when reviewing Flutter widgets and State classes in Dart."
metadata:
  version: "1.0.0"
---

# Flutter app review (Lite)

Review Flutter widgets and `State` classes against concrete criteria and report findings with a fix.

## When to use

- "Review this widget".
- A list is slow or drops frames.
- Review of a `State` class and its `dispose`.
- Accessibility audit of one screen.

Use it only on the user's own code.

## When NOT to use

- Native Android or iOS code: use android-compose-review or swiftui-ios-review.
- Store submission checks: use mobile-store-release-gate.
- Dart outside Flutter apps (servers, CLIs): the rules target widgets and State classes.
- Runtime jank profiling: use Flutter DevTools; this review is static.
- Translation readiness: use i18n-extraction-audit.

## Agent flow

1. List the widgets and `State` classes of the target files.
2. Run the scanner: `sh scripts/scan.sh <file.dart|directory>`. It prints `file:line: RULE message` and exits 0 (no findings), 1 (findings) or 2 (usage error).
3. Verify every high finding by reading the code: the scanner is line based and heuristic.
4. Propose minimal changes: `ListView.builder`, `dispose`, `mounted`, `Semantics`.
5. Check the accessibility of every control by hand with `references/checklist.md`.
6. Deliver a prioritised report: errors first, then warnings.

## Rules covered by the scanner

- SK071-R01 `ListView(children: ...)` that generates items instead of `ListView.builder`.
- SK071-R03 `TextEditingController`, `AnimationController` or `FocusNode` never disposed.
- SK071-R04 `StreamSubscription` never cancelled.
- SK071-R06 `IconButton` without `tooltip`, `Image` without `semanticLabel` or `excludeFromSemantics`.

The other rules (nested `shrinkWrap`, `BuildContext` after `await`, `GestureDetector` without `Semantics`, wide `setState`) are in the checklist and need manual review in Lite.

## Limits

The scanner never runs Flutter or the analysed code, and reads only the files you pass.
