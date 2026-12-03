import 'errors.dart';
import 'finding.dart';
import 'sanitizer.dart';

/// Largest source text, in characters, that [analyzeSource] accepts.
const int maxSourceLength = 2000000;

const String _scrollers = 'ListView|GridView|SingleChildScrollView|CustomScrollView';
const String _controllers = 'TextEditingController|AnimationController|FocusNode';

final RegExp _scrollName = RegExp(r'^(' + _scrollers + r')(\.\w+)?$');
final RegExp _listView = RegExp(r'\bListView\s*\(');
final RegExp _childrenKey = RegExp(r'\bchildren\s*:');
final RegExp _generated = RegExp(r'\.map\s*\(|List\.generate\s*\(|\bfor\s*\(|\.\.\.');
final RegExp _shrinkWrap = RegExp(r'\bshrinkWrap\s*:\s*true\b');
final RegExp _stateClass = RegExp(r'\bclass\s+(\w+)[^{;]*?\bextends\s+State\s*<[^{;]*\{');
final RegExp _controllerDecl = RegExp(r'\b(' + _controllers + r')\??\s+(\w+)\s*(?:=|;)');
final RegExp _controllerAssign = RegExp(r'\b(\w+)\s*=\s*(' + _controllers + r')\s*\(');
final RegExp _subscriptionDecl = RegExp(r'\bStreamSubscription(?:<[\w<>?,\s]*>)?\??\s+(\w+)\s*(?:=|;)');
final RegExp _subscriptionAssign = RegExp(r'\b(\w+)\s*=\s*[^;=]*?\.listen\s*\(');
final RegExp _awaitWord = RegExp(r'\bawait\b');
final RegExp _asyncTail = RegExp(r'\basync\s*\*?\s*$');
final RegExp _mountedWord = RegExp(r'\bmounted\b');
final RegExp _contextUse = RegExp(r'(?<![\w$.])context\b(?!\s*:|\.mounted)|(?<=\bthis\.)context\b(?!\s*:|\.mounted)');
final RegExp _contextParam = RegExp(
  r'\(\s*(?:final\s+)?(?:BuildContext\s+)?context\s*(?:,\s*[^()]*)?\)\s*(?:async\s*)?$',
);
final RegExp _iconButton = RegExp(r'\bIconButton(?:\.\w+)?\s*\(');
final RegExp _tooltipKey = RegExp(r'\btooltip\s*:');
final RegExp _image = RegExp(r'\bImage(?:\.(?:asset|network|file|memory))?\s*\(');
final RegExp _imageLabel = RegExp(r'\b(?:semanticLabel|excludeFromSemantics)\s*:');
final RegExp _gesture = RegExp(r'\bGestureDetector\s*\(');
final RegExp _gestureExcluded = RegExp(r'\bexcludeFromSemantics\s*:\s*true\b');
final RegExp _semanticsName = RegExp(r'^(Semantics|MergeSemantics|ExcludeSemantics)$');
final RegExp _scaffold = RegExp(r'\bScaffold\s*\(');
final RegExp _setState = RegExp(r'\bsetState\s*\(');
final RegExp _nameBefore = RegExp(r'([A-Za-z_$][\w$.]*)\s*$');

/// Reviews one Dart [source] text and returns its findings in a stable order.
///
/// Comments and string literals are ignored. Throws a [LimitError] when [source] is longer than
/// [maxSourceLength] characters.
List<Finding> analyzeSource(String source, {String file = 'input.dart'}) {
  if (source.length > maxSourceLength) {
    throw LimitError('source larger than $maxSourceLength characters');
  }
  final scan = _Scan(sanitizeDart(source), file)..run();
  final unique = <String, Finding>{};
  for (final finding in scan.findings) {
    unique['${finding.line}|${finding.rule}|${finding.message}'] = finding;
  }
  return unique.values.toList()..sort(compareFindings);
}

class _Block {
  const _Block(this.open, this.close);

  final int open;
  final int close;
}

class _Decl {
  const _Decl(this.type, this.offset);

  final String type;
  final int offset;
}

class _Scan {
  _Scan(this.s, this.file) {
    for (var i = 0; i < s.length; i++) {
      if (s.codeUnitAt(i) == 10) {
        _starts.add(i + 1);
      }
    }
  }

  final String s;
  final String file;
  final List<int> _starts = <int>[0];
  final List<Finding> findings = <Finding>[];

  void run() {
    _listViews();
    _shrinkWraps();
    for (final block in _stateClasses()) {
      _disposal(block);
      _screenSetState(block);
    }
    _subscriptions();
    _asyncContext();
    _accessibility();
    _gestures();
  }

  int _lineOf(int offset) {
    var lo = 0;
    var hi = _starts.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (_starts[mid] <= offset) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo + 1;
  }

  void _add(String rule, Severity severity, int offset, String message) {
    findings.add(Finding(rule: rule, severity: severity, file: file, line: _lineOf(offset), message: message));
  }

  int _matching(int open) {
    var depth = 0;
    for (var i = open; i < s.length; i++) {
      final c = s[i];
      if (c == '(' || c == '[' || c == '{') {
        depth++;
      } else if (c == ')' || c == ']' || c == '}') {
        depth--;
        if (depth == 0) {
          return i;
        }
      }
    }
    return s.length;
  }

  /// Indexes of the unmatched opening brackets around [offset], innermost first.
  List<int> _enclosers(int offset) {
    final result = <int>[];
    var depth = 0;
    for (var i = offset - 1; i >= 0; i--) {
      final c = s[i];
      if (c == ')' || c == ']' || c == '}') {
        depth++;
      } else if (c == '(' || c == '[' || c == '{') {
        if (depth == 0) {
          result.add(i);
        } else {
          depth--;
        }
      }
    }
    return result;
  }

  String _callName(int open) {
    final from = open > 80 ? open - 80 : 0;
    final match = _nameBefore.firstMatch(s.substring(from, open));
    return match == null ? '' : match[1]!;
  }

  String _args(RegExpMatch match) {
    final open = match.end - 1;
    return s.substring(open, _matching(open));
  }

  List<_Block> _stateClasses() {
    return <_Block>[for (final m in _stateClass.allMatches(s)) _Block(m.end - 1, _matching(m.end - 1))];
  }

  void _listViews() {
    for (final m in _listView.allMatches(s)) {
      final args = _args(m);
      final key = args.indexOf(_childrenKey);
      if (key >= 0 && _generated.hasMatch(args.substring(key))) {
        _add(
          'SK071-R01',
          Severity.warning,
          m.start,
          'ListView(children: ...) builds every generated item up front; '
              'use ListView.builder with itemCount and itemBuilder.',
        );
      }
    }
  }

  void _shrinkWraps() {
    for (final m in _shrinkWrap.allMatches(s)) {
      var scrollers = 0;
      for (final e in _enclosers(m.start)) {
        if (s[e] == '(' && _scrollName.hasMatch(_callName(e))) {
          scrollers++;
        }
      }
      if (scrollers >= 2) {
        _add(
          'SK071-R02',
          Severity.warning,
          m.start,
          'shrinkWrap: true inside another scrollable disables lazy layout; '
              'remove the outer scroll, or use CustomScrollView with slivers.',
        );
      }
    }
  }

  bool _calls(String text, String name, String method) {
    return RegExp(r'\b' + RegExp.escape(name) + r'\s*\??\s*\.\s*' + method + r'\s*\(').hasMatch(text);
  }

  void _disposal(_Block block) {
    final body = s.substring(block.open, block.close);
    final decls = <String, _Decl>{};
    for (final m in _controllerDecl.allMatches(body)) {
      decls.putIfAbsent(m[2]!, () => _Decl(m[1]!, block.open + m.start));
    }
    for (final m in _controllerAssign.allMatches(body)) {
      decls.putIfAbsent(m[1]!, () => _Decl(m[2]!, block.open + m.start));
    }
    decls.forEach((name, decl) {
      if (!_calls(body, name, 'dispose')) {
        _add(
          'SK071-R03',
          Severity.error,
          decl.offset,
          '${decl.type} $name is never disposed; call $name.dispose() in dispose() before super.dispose().',
        );
      }
    });
  }

  void _subscriptions() {
    final decls = <String, int>{};
    for (final m in _subscriptionDecl.allMatches(s)) {
      decls.putIfAbsent(m[1]!, () => m.start);
    }
    for (final m in _subscriptionAssign.allMatches(s)) {
      decls.putIfAbsent(m[1]!, () => m.start);
    }
    decls.forEach((name, offset) {
      if (!_calls(s, name, 'cancel')) {
        _add(
          'SK071-R04',
          Severity.error,
          offset,
          'StreamSubscription $name is never cancelled; call $name.cancel() in dispose().',
        );
      }
    });
  }

  int? _asyncBody(int offset) {
    for (final e in _enclosers(offset)) {
      if (s[e] == '{') {
        final from = e > 20 ? e - 20 : 0;
        if (_asyncTail.hasMatch(s.substring(from, e))) {
          return e;
        }
      }
    }
    return null;
  }

  int _statementEnd(int from, int limit) {
    var depth = 0;
    for (var i = from; i < limit; i++) {
      final c = s[i];
      if (c == '(' || c == '[' || c == '{') {
        depth++;
      } else if (c == ')' || c == ']' || c == '}') {
        if (depth == 0) {
          return i;
        }
        depth--;
      } else if (c == ';' && depth == 0) {
        return i + 1;
      }
    }
    return limit;
  }

  bool _ownsContext(int offset, int body) {
    for (final e in _enclosers(offset)) {
      if (e <= body) {
        break;
      }
      if (s[e] == '{') {
        final from = e > 80 ? e - 80 : 0;
        if (_contextParam.hasMatch(s.substring(from, e))) {
          return true;
        }
      }
    }
    return false;
  }

  bool _isParamDecl(RegExpMatch use) {
    final before = s.substring(use.start > 1 ? use.start - 1 : 0, use.start);
    return before == '(' && RegExp(r'^\s*\)\s*(?:async\s*)?(?:\{|=>)').hasMatch(s.substring(use.end));
  }

  void _asyncContext() {
    final reported = <int>{};
    for (final m in _awaitWord.allMatches(s)) {
      final body = _asyncBody(m.start);
      if (body == null) {
        continue;
      }
      final bodyEnd = _matching(body);
      final from = _statementEnd(m.end, bodyEnd);
      for (final use in _contextUse.allMatches(s, from)) {
        if (use.start >= bodyEnd || _mountedWord.hasMatch(s.substring(from, use.start))) {
          break;
        }
        if (_ownsContext(use.start, body) || _isParamDecl(use)) {
          continue;
        }
        if (reported.add(use.start)) {
          _add(
            'SK071-R05',
            Severity.error,
            use.start,
            'BuildContext used after await without a mounted check; '
                'guard with if (!context.mounted) return; (or if (!mounted) return; in a State).',
          );
        }
        break;
      }
    }
  }

  void _accessibility() {
    for (final m in _iconButton.allMatches(s)) {
      if (!_tooltipKey.hasMatch(_args(m))) {
        _add(
          'SK071-R06',
          Severity.warning,
          m.start,
          'IconButton has no tooltip; add a tooltip so screen readers can announce the action.',
        );
      }
    }
    for (final m in _image.allMatches(s)) {
      if (!_imageLabel.hasMatch(_args(m))) {
        _add(
          'SK071-R06',
          Severity.warning,
          m.start,
          'Image has no semanticLabel or excludeFromSemantics; '
              'add a semanticLabel, or excludeFromSemantics: true when decorative.',
        );
      }
    }
  }

  void _gestures() {
    for (final m in _gesture.allMatches(s)) {
      var wrapped = _gestureExcluded.hasMatch(_args(m));
      for (final e in _enclosers(m.start)) {
        if (s[e] == '(' && _semanticsName.hasMatch(_callName(e))) {
          wrapped = true;
        }
      }
      if (!wrapped) {
        _add(
          'SK071-R07',
          Severity.warning,
          m.start,
          'GestureDetector is not wrapped in Semantics; '
              'wrap it in Semantics(button: true, label: ..., child: ...) or use an InkWell or button widget.',
        );
      }
    }
  }

  void _screenSetState(_Block block) {
    final body = s.substring(block.open, block.close);
    if (!_scaffold.hasMatch(body)) {
      return;
    }
    for (final m in _setState.allMatches(body)) {
      _add(
        'SK071-R08',
        Severity.info,
        block.open + m.start,
        'Scope warning: setState in a screen-level State rebuilds the whole Scaffold; '
            'move the changing part into a smaller StatefulWidget or a ValueListenableBuilder.',
      );
    }
  }
}
