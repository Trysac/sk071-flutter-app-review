# Rules

The scanner removes comments and string literals first, so patterns inside them never trigger. All rules are heuristic.

## SK071-R01

What: `ListView(children: ...)` whose children are generated (`.map(`, `List.generate(`, `for (`, spread). Severity warning.
Why: every item is built up front, even off screen.
Fix: use `ListView.builder` with `itemCount` and `itemBuilder`.
Caveat: a static short list is not reported; a generated list that is always tiny is.

## SK071-R02

What: `shrinkWrap: true` in a scrollable nested inside another scrollable. Severity warning.
Why: `shrinkWrap` lays out all children and defeats laziness.
Fix: remove the outer scroll or use `CustomScrollView` with slivers.
Caveat: only direct widget nesting in one file is seen.

## SK071-R03

What: a `TextEditingController`, `AnimationController` or `FocusNode` field of a `State` class without `.dispose()`. Severity error.
Why: leaked listeners and tickers.
Fix: call `name.dispose()` in `dispose()` before `super.dispose()`.
Caveat: a dispose done through a helper function is not seen.

## SK071-R04

What: a `StreamSubscription` (or a value assigned from `.listen(`) without `.cancel()`. Severity error.
Why: the stream keeps the object alive.
Fix: call `name.cancel()` in `dispose()`.
Caveat: subscriptions kept in a collection are reported unless the name is cancelled.

## SK071-R05

What: `BuildContext` used after an `await` in an async body without a `mounted` check between them. Severity error.
Why: the widget may be gone after the await.
Fix: `if (!context.mounted) return;` (or `if (!mounted) return;`) before the use.
Caveat: a closure that declares its own `context` parameter is skipped for uses inside it; any `mounted` mention between the await and the use counts as a guard.

## SK071-R06

What: `IconButton` without `tooltip`; `Image` without `semanticLabel` or `excludeFromSemantics`. Severity warning.
Why: screen readers cannot name the control.
Fix: add a `tooltip` or a `semanticLabel`, or `excludeFromSemantics: true` for decoration.
Caveat: labels supplied by a wrapping widget are not seen.

## SK071-R07

What: `GestureDetector` with no `Semantics`, `MergeSemantics` or `ExcludeSemantics` around it. Severity warning.
Why: gestures alone are invisible to assistive technology.
Fix: wrap it in `Semantics(button: true, label: ..., child: ...)` or use `InkWell` or a button.
Caveat: `excludeFromSemantics: true` silences the rule.

## SK071-R08

What: `setState` inside a `State` class whose code builds a `Scaffold`. Severity info (scope warning).
Why: the whole screen rebuilds on each change.
Fix: move the changing part into a smaller `StatefulWidget` or a `ValueListenableBuilder`.
Caveat: this is a hint, not a defect.
