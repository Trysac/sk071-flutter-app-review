import 'dart:io';

import 'package:test/test.dart';

const script = 'skill/flutter-app-review/scripts/scan.sh';

ProcessResult scan(List<String> args) => Process.runSync('sh', <String>[script, ...args]);

void main() {
  final skip = Platform.isWindows ? 'sh is not available' : null;
  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('flutter_review_skill_');
  });

  tearDown(() {
    tmp.deleteSync(recursive: true);
  });

  String fixture(String name) {
    final text = File('test/fixtures/$name.dart.txt').readAsStringSync();
    final target = File('${tmp.path}/$name.dart')..writeAsStringSync(text);
    return target.path;
  }

  test('Lite scanner reports its rules on the bad fixture', () {
    final result = scan(<String>[fixture('bad_screen')]);
    expect(result.exitCode, 1);
    final out = result.stdout as String;
    for (final rule in <String>['SK071-R01', 'SK071-R03', 'SK071-R04', 'SK071-R06']) {
      expect(out, contains(rule));
    }
    expect(out, matches(RegExp(r'bad_screen\.dart:\d+: SK071-R0\d ')));
  }, skip: skip);

  test('Lite scanner is silent on the good fixture', () {
    final result = scan(<String>[fixture('good_screen')]);
    expect(result.exitCode, 0);
    expect(result.stdout, '');
  }, skip: skip);

  test('Lite scanner accepts a directory and rejects bad usage', () {
    fixture('bad_screen');
    expect(scan(<String>[tmp.path]).exitCode, 1);
    expect(scan(<String>[]).exitCode, 2);
    expect(scan(<String>['${tmp.path}/missing.dart']).exitCode, 2);
    File('${tmp.path}/notes.txt').writeAsStringSync('x');
    expect(scan(<String>['${tmp.path}/notes.txt']).exitCode, 2);
  }, skip: skip);
}
