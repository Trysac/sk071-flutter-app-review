import 'dart:io';

import 'package:test/test.dart';
import 'package:trysac_flutter_app_review/trysac_flutter_app_review.dart';

void main() {
  test('--format json and --format md are accepted', () {
    expect(parseArgs('check lib --format json'.split(' ')).format, 'json');
    expect(parseArgs('check lib --format md'.split(' ')).format, 'md');
  });

  test('README.md has the required sections within 70 lines', () {
    final lines = File('README.md').readAsLinesSync();
    expect(lines.length, lessThanOrEqualTo(70));
    final text = lines.join('\n');
    for (final heading in <String>['## Install', '## Usage', '## Exit codes']) {
      expect(text, contains(heading));
    }
  });

  test('docs/usage.md and docs/rules.md exist', () {
    expect(File('docs/usage.md').existsSync(), isTrue);
    expect(File('docs/rules.md').existsSync(), isTrue);
  });

  test('skill/flutter-app-review/SKILL.md keeps the Use when clause', () {
    final text = File('skill/flutter-app-review/SKILL.md').readAsStringSync();
    expect(text, contains('Use when'));
  });

  test('the public skill never mentions the private pack paths', () {
    final text = File('skill/flutter-app-review/SKILL.md').readAsStringSync();
    for (final path in <String>['pro/flutter-app-review/', 'templates/report.md', 'pro/listing.md']) {
      expect(text, isNot(contains(path)));
    }
  });
}
