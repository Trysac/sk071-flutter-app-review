# Flutter review checklist

Work through each item per screen. Items marked (scanner) are checked by `scripts/scan.sh`.

## Lists and scrolling

- [ ] (scanner, R01) No `ListView(children: items.map(...).toList())`; use `ListView.builder` with `itemCount` and `itemBuilder`.
- [ ] (R02) No `shrinkWrap: true` in a list nested inside another scrollable; use slivers (`CustomScrollView`).

## Resources

- [ ] (scanner, R03) Every `TextEditingController`, `AnimationController` and `FocusNode` field has a `.dispose()` call in `dispose()`.
- [ ] (scanner, R04) Every `StreamSubscription` has a `.cancel()` call.

## Async safety

- [ ] (R05) After an `await`, `BuildContext` is used only after `if (!context.mounted) return;` (or `if (!mounted) return;` in a `State`).

## Accessibility

- [ ] (scanner, R06) `IconButton` has a `tooltip`.
- [ ] (scanner, R06) `Image` has a `semanticLabel`, or `excludeFromSemantics: true` when decorative.
- [ ] (R07) `GestureDetector` is wrapped in `Semantics(button: true, label: ...)` or replaced by `InkWell` or a button.

## State scope

- [ ] (R08) `setState` in a full-screen `State` rebuilds the whole `Scaffold`; move the changing part into a smaller widget.

## Report

Order by severity, give `file:line`, the problem and the minimal fix.
