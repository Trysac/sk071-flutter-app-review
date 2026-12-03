import 'package:test/test.dart';
import 'package:trysac_flutter_app_review/trysac_flutter_app_review.dart';

List<String> ids(String source) => <String>[for (final f in analyzeSource(source)) f.rule];

void main() {
  group('sanitizeDart', () {
    test('blanks line comments and keeps the length', () {
      expect(sanitizeDart('a // b\nc'), 'a     \nc');
    });

    test('blanks nested block comments', () {
      const source = 'x /* a /* b */ IconButton( */ y';
      final clean = sanitizeDart(source);
      expect(clean.length, source.length);
      expect(clean.contains('IconButton'), isFalse);
      expect(clean.endsWith('y'), isTrue);
    });

    test('blanks plain, raw, triple and interpolated strings', () {
      const source = """a('IconButton(') + r'GestureDetector(' + '''ListView(\n''' + 'x \${m['k']} y'""";
      final clean = sanitizeDart(source);
      expect(clean.length, source.length);
      expect(clean.contains('IconButton'), isFalse);
      expect(clean.contains('GestureDetector'), isFalse);
      expect(clean.contains('ListView'), isFalse);
      expect(clean.contains("m['k']"), isFalse);
      expect(clean.contains('\n'), isTrue);
    });

    test('handles escapes, unterminated strings and unterminated comments', () {
      expect(sanitizeDart("'a\\'b' c").trim(), 'c');
      expect(sanitizeDart("'open\nnext"), '     \nnext');
      expect(sanitizeDart('/* never closed').trim(), isEmpty);
      expect(sanitizeDart("'never closed").trim(), isEmpty);
      expect(sanitizeDart("'\${a").trim(), isEmpty);
    });

    test('does not treat an identifier ending in r as a raw string', () {
      expect(sanitizeDart("bar'x'"), 'bar   ');
    });
  });

  group('SK071-R01', () {
    test('flags ListView with generated children', () {
      expect(ids('w() => ListView(children: items.map((e) => Text(e)).toList());'), contains('SK071-R01'));
      expect(ids('w() => ListView(children: [for (final e in a) Text(e)]);'), contains('SK071-R01'));
    });

    test('accepts builder and static children', () {
      expect(ids('w() => ListView.builder(itemCount: 3, itemBuilder: (c, i) => Text("x"));'), isEmpty);
      expect(ids('w() => ListView(children: [Text("a"), Text("b")]);'), isEmpty);
      expect(ids('w() => MyListView(children: items.map(f).toList());'), isEmpty);
    });
  });

  group('SK071-R02', () {
    test('flags shrinkWrap inside a nested scroll', () {
      const source = 'w() => SingleChildScrollView(child: ListView(shrinkWrap: true, children: []));';
      expect(ids(source), contains('SK071-R02'));
    });

    test('accepts shrinkWrap without an outer scroll', () {
      expect(ids('w() => Column(children: [ListView(shrinkWrap: true, children: [])]);'), isEmpty);
      expect(ids('w() => ListView(shrinkWrap: false);'), isEmpty);
    });
  });

  group('SK071-R03', () {
    const leaking = '''
class _S extends State<W> {
  final TextEditingController c = TextEditingController();
  late final ctrl = AnimationController(vsync: this);
  FocusNode? node;
  Widget build(BuildContext context) => Text('x');
}
''';

    test('flags controllers without dispose', () {
      final found = analyzeSource(leaking).where((f) => f.rule == 'SK071-R03').toList();
      expect(found.length, 3);
      expect(found.first.severity, Severity.error);
      expect(found.first.line, 2);
      expect(found.first.message, contains('c.dispose()'));
    });

    test('accepts disposed controllers', () {
      const source = '''
class _S extends State<W> {
  final TextEditingController c = TextEditingController();
  FocusNode? node;
  void dispose() {
    c.dispose();
    node?.dispose();
    super.dispose();
  }
}
''';
      expect(ids(source), isEmpty);
    });

    test('ignores classes that are not State classes', () {
      expect(ids('class P { final TextEditingController c = TextEditingController(); }'), isEmpty);
    });
  });

  group('SK071-R04', () {
    test('flags a subscription without cancel', () {
      expect(ids('class A { StreamSubscription<List<int>>? sub; }'), contains('SK071-R04'));
      expect(ids('class A { void f() { final s = stream.listen((e) {}); } }'), contains('SK071-R04'));
    });

    test('accepts a cancelled subscription', () {
      expect(ids('class A { StreamSubscription<int>? sub; void d() { sub?.cancel(); } }'), isEmpty);
    });
  });

  group('SK071-R05', () {
    test('flags context use after await', () {
      const source = '''
Future<void> go(BuildContext context) async {
  await load();
  Navigator.of(context).pop();
}
''';
      final found = analyzeSource(source).where((f) => f.rule == 'SK071-R05').toList();
      expect(found.length, 1);
      expect(found.single.line, 3);
    });

    test('accepts a mounted guard', () {
      const source = '''
Future<void> go(BuildContext context) async {
  await load();
  if (!context.mounted) return;
  Navigator.of(context).pop();
}
''';
      expect(ids(source), isEmpty);
      expect(ids('Future<void> g() async { await a(); if (!mounted) return; x(this.context); }'), isEmpty);
    });

    test('accepts context used only before await or inside the awaited call', () {
      expect(ids('Future<void> g(BuildContext context) async { await use(context); }'), isEmpty);
      expect(ids('Future<void> g(BuildContext context) async { use(context); await a(); }'), isEmpty);
    });

    test('flags a closure inside a builder that declares a context parameter', () {
      const source = '''
class W extends StatelessWidget {
  Widget build(BuildContext context) {
    return Builder(builder: (context) {
      return TextButton(onPressed: () async {
        await save();
        Navigator.of(context).pop();
      }, child: Text('x'));
    });
  }
}
''';
      expect(ids(source), contains('SK071-R05'));
    });

    test('ignores a nested closure with its own context parameter', () {
      const source = '''
Future<void> f() async {
  await save();
  final w = Builder(builder: (context) { return Text(Theme.of(context).toString()); });
}
''';
      expect(ids(source), isEmpty);
    });

    test('finds an await inside an if condition and reports each use once', () {
      const source = '''
Future<void> f(BuildContext context) async {
  if (await ok()) {
    show(context);
  }
  await again();
  show(context);
}
''';
      final found = analyzeSource(source).where((f) => f.rule == 'SK071-R05').toList();
      expect(found.map((f) => f.line), <int>[3, 6]);
    });

    test('ignores await outside async bodies and named arguments', () {
      expect(ids('void f() { await x; use(context); }'), isEmpty);
      expect(ids('Future<void> f() async { await a(); g(context: c); }'), isEmpty);
    });
  });

  group('SK071-R06', () {
    test('flags IconButton without tooltip', () {
      final found = analyzeSource('\n\nIconButton(onPressed: f)');
      expect(found.single.rule, 'SK071-R06');
      expect(found.single.line, 3);
    });

    test('flags Image without semantics', () {
      expect(ids('w() => Image.network("u");'), contains('SK071-R06'));
      expect(ids('w() => Image(image: a);'), contains('SK071-R06'));
    });

    test('accepts labelled controls', () {
      expect(ids('w() => IconButton(tooltip: "Add", onPressed: f);'), isEmpty);
      expect(ids('w() => Image.asset("a", semanticLabel: "Logo");'), isEmpty);
      expect(ids('w() => Image.asset("a", excludeFromSemantics: true);'), isEmpty);
      expect(ids('w() => NetworkImage("u");'), isEmpty);
    });
  });

  group('SK071-R07', () {
    test('flags a bare GestureDetector', () {
      expect(ids('w() => Column(children: [GestureDetector(onTap: f, child: Text("x"))]);'), contains('SK071-R07'));
    });

    test('accepts a Semantics wrapper or exclusion', () {
      expect(ids('w() => Semantics(label: "a", child: GestureDetector(onTap: f));'), isEmpty);
      expect(ids('w() => GestureDetector(onTap: f, excludeFromSemantics: true);'), isEmpty);
    });
  });

  group('SK071-R08', () {
    test('flags setState in a Scaffold State', () {
      const source = '''
class _S extends State<HomeScreen> {
  void bump() { setState(() {}); }
  Widget build(BuildContext context) => Scaffold(body: Text('x'));
}
''';
      final found = analyzeSource(source);
      expect(found.single.rule, 'SK071-R08');
      expect(found.single.severity, Severity.info);
      expect(found.single.message, startsWith('Scope warning'));
    });

    test('accepts setState in a small widget', () {
      const source = '''
class _S extends State<Counter> {
  void bump() { setState(() {}); }
  Widget build(BuildContext context) => Text('x');
}
''';
      expect(ids(source), isEmpty);
    });
  });

  group('general', () {
    test('patterns in comments and strings do not trigger', () {
      const source = '''
// ListView(children: items.map(f).toList()) and IconButton(onPressed: f)
const a = 'GestureDetector( IconButton( Image.asset(';
/* TextEditingController c = TextEditingController(); */
''';
      expect(ids(source), isEmpty);
    });

    test('output is stable and sorted', () {
      const source = 'w() => Column(children: [IconButton(onPressed: f), Image.asset("a")]);';
      final first = analyzeSource(source).map((f) => f.toJson()).toList();
      final second = analyzeSource(source).map((f) => f.toJson()).toList();
      expect(first, second);
    });

    test('rejects oversized input with a typed error', () {
      expect(
        () => analyzeSource('a' * (maxSourceLength + 1)),
        throwsA(isA<LimitError>().having((e) => e.code, 'code', 'limit_exceeded')),
      );
    });

    test('errors carry stable codes and clip long text', () {
      expect(UsageError('x').code, 'usage');
      expect(UsageError('x'), isA<FlutterReviewError>());
      expect(clip('a' * 300).length, 103);
      expect(clip('short'), 'short');
    });

    test('severity parsing and finding json', () {
      expect(Severity.parse('warning'), Severity.warning);
      expect(Severity.parse('nope'), isNull);
      const finding = Finding(rule: 'R', severity: Severity.info, file: 'f.dart', line: 2, message: 'm');
      expect(finding.toJson(), <String, Object>{
        'rule': 'R',
        'severity': 'info',
        'file': 'f.dart',
        'line': 2,
        'message': 'm',
      });
    });

    test('compareFindings orders by line, rule and message', () {
      const a = Finding(rule: 'B', severity: Severity.info, file: 'f', line: 1, message: 'm');
      const b = Finding(rule: 'A', severity: Severity.info, file: 'f', line: 2, message: 'm');
      const c = Finding(rule: 'A', severity: Severity.info, file: 'f', line: 2, message: 'n');
      const d = Finding(rule: 'C', severity: Severity.info, file: 'f', line: 2, message: 'a');
      final list = <Finding>[d, c, b, a]..sort(compareFindings);
      expect(list, <Finding>[a, b, c, d]);
    });
  });
}
