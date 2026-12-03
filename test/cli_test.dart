import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:trysac_flutter_app_review/flutter_review_cli.dart' as entry;
import 'package:trysac_flutter_app_review/trysac_flutter_app_review.dart';

const allRules = <String>[
  'SK071-R01',
  'SK071-R02',
  'SK071-R03',
  'SK071-R04',
  'SK071-R05',
  'SK071-R06',
  'SK071-R07',
  'SK071-R08',
];

class CliResult {
  CliResult(this.code, this.out, this.err);

  final int code;
  final String out;
  final String err;
}

CliResult run(List<String> args) {
  final out = StringBuffer();
  final err = StringBuffer();
  final code = runCli(args, out, err);
  return CliResult(code, out.toString(), err.toString());
}

Set<String> ruleSet(String json) {
  final doc = jsonDecode(json) as Map<String, dynamic>;
  return <String>{for (final f in doc['findings'] as List<dynamic>) (f as Map<String, dynamic>)['rule'] as String};
}

void main() {
  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('flutter_review_');
  });

  tearDown(() {
    tmp.deleteSync(recursive: true);
  });

  String fixture(String name, [String? relative]) {
    final text = File('test/fixtures/$name.dart.txt').readAsStringSync();
    final target = File('${tmp.path}/${relative ?? '$name.dart'}');
    target.parent.createSync(recursive: true);
    target.writeAsStringSync(text);
    return target.path;
  }

  group('end to end', () {
    test('the bad fixture reports every rule and exits 1', () {
      final result = run(<String>['check', fixture('bad_screen'), '--format', 'json']);
      expect(result.code, 1);
      expect(ruleSet(result.out), allRules.toSet());
      final doc = jsonDecode(result.out) as Map<String, dynamic>;
      expect(doc['tool'], 'flutter-review');
      expect((doc['summary'] as Map<String, dynamic>)['total'], greaterThanOrEqualTo(8));
    });

    test('the good fixture reports nothing and exits 0', () {
      final json = run(<String>['check', fixture('good_screen')]);
      expect(json.code, 0);
      expect(ruleSet(json.out), isEmpty);
      final md = run(<String>['check', fixture('good_screen'), '--format=md']);
      expect(md.code, 0);
      expect(md.out, '# flutter-review report\n\nNo findings.\n');
    });

    test('each rule fires on the bad fixture and not on the good one', () {
      final bad = ruleSet(run(<String>['check', fixture('bad_screen')]).out);
      final good = ruleSet(run(<String>['check', fixture('good_screen')]).out);
      for (final rule in allRules) {
        expect(bad, contains(rule));
        expect(good, isNot(contains(rule)));
      }
    });

    test('markdown output lists findings with their fix', () {
      final result = run(<String>['check', fixture('bad_screen'), '--format', 'md']);
      expect(result.code, 1);
      expect(result.out, startsWith('# flutter-review report\n\nFindings: '));
      expect(result.out, contains('- **SK071-R03** [error] `'));
      expect(result.out, contains('call _name.dispose()'));
    });

    test('--min-severity filters the findings', () {
      final errors = ruleSet(run(<String>['check', fixture('bad_screen'), '--min-severity', 'error']).out);
      expect(errors, <String>{'SK071-R03', 'SK071-R04', 'SK071-R05'});
      final warnings = ruleSet(run(<String>['check', fixture('bad_screen'), '--min-severity=warning']).out);
      expect(warnings, isNot(contains('SK071-R08')));
      expect(warnings, contains('SK071-R01'));
    });

    test('output is byte-identical across runs', () {
      final path = fixture('bad_screen');
      expect(run(<String>['check', path]).out, run(<String>['check', path]).out);
      expect(run(<String>['check', path, '--format', 'md']).out, run(<String>['check', path, '--format', 'md']).out);
    });

    test('directories are walked in order, skipping hidden and build folders', () {
      fixture('bad_screen', 'proj/lib/b.dart');
      fixture('good_screen', 'proj/lib/a.dart');
      fixture('bad_screen', 'proj/.hidden/x.dart');
      fixture('bad_screen', 'proj/build/y.dart');
      File('${tmp.path}/proj/notes.txt').writeAsStringSync('not dart');
      final result = run(<String>['check', '${tmp.path}/proj/']);
      expect(result.code, 1);
      final doc = jsonDecode(result.out) as Map<String, dynamic>;
      final files = <String>{
        for (final f in doc['findings'] as List<dynamic>) (f as Map<String, dynamic>)['file'] as String,
      };
      expect(files, <String>{'lib/b.dart'});
    });

    test('the real entry point runs', () {
      final result = Process.runSync(Platform.resolvedExecutable, <String>[
        'run',
        'lib/flutter_review_cli.dart',
        'check',
        fixture('bad_screen'),
        '--format',
        'json',
      ]);
      expect(result.exitCode, 1);
      expect(ruleSet(result.stdout as String), allRules.toSet());
    }, timeout: const Timeout(Duration(minutes: 2)));
  });

  group('usage errors exit 2', () {
    test('missing or unknown command and options', () {
      expect(run(<String>[]).code, 2);
      expect(run(<String>['scan', 'x.dart']).code, 2);
      expect(run(<String>['check']).code, 2);
      expect(run(<String>['check', 'a.dart', 'b.dart']).code, 2);
      expect(run(<String>['check', 'a.dart', '--verbose']).code, 2);
      expect(run(<String>['check', 'a.dart', '--format']).code, 2);
      expect(run(<String>['check', 'a.dart', '--format', 'xml']).code, 2);
      expect(run(<String>['check', 'a.dart', '--min-severity', 'fatal']).code, 2);
    });

    test('paths that are not reviewable', () {
      expect(run(<String>['check', '${tmp.path}/missing.dart']).code, 2);
      File('${tmp.path}/notes.txt').writeAsStringSync('x');
      final result = run(<String>['check', '${tmp.path}/notes.txt']);
      expect(result.code, 2);
      expect(result.err, contains('not a .dart file'));
      expect(result.out, isEmpty);
      Directory('${tmp.path}/empty').createSync();
      expect(run(<String>['check', '${tmp.path}/empty']).code, 2);
    });

    test('oversized files exit 2 with a limit message', () {
      final big = File('${tmp.path}/big.dart')..writeAsStringSync('a' * (maxSourceLength + 1));
      final result = run(<String>['check', big.path]);
      expect(result.code, 2);
      expect(result.err, contains('larger than'));
    });

    test('help prints the usage and exits 0', () {
      final result = run(<String>['--help']);
      expect(result.code, 0);
      expect(result.out, usageText);
    });

    test('the entry point exposes main', () {
      expect(entry.main, isA<Function>());
    });

    test('parseArgs returns the defaults', () {
      final options = parseArgs(<String>['check', 'lib']);
      expect(options.path, 'lib');
      expect(options.format, 'json');
      expect(options.minSeverity, Severity.info);
      expect(options.help, isFalse);
    });
  });
}
