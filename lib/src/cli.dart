import 'dart:convert';
import 'dart:io';

import 'analyzer.dart';
import 'errors.dart';
import 'finding.dart';

/// Version printed in reports.
const String toolVersion = '0.1.0';

/// Largest number of `.dart` files a directory review accepts.
const int maxFiles = 5000;

/// Help text of the command line.
const String usageText =
    'Usage: flutter-review check <path> [--format json|md] [--min-severity error|warning|info]\n'
    'Reviews .dart files for Flutter widget, State, list and Semantics issues.\n'
    'Exit codes: 0 no findings, 1 findings, 2 usage error.\n';

/// Parsed command line options.
class CliOptions {
  /// Creates options.
  const CliOptions({required this.path, required this.format, required this.minSeverity, this.help = false});

  /// File or directory to review.
  final String path;

  /// Output format, `json` or `md`.
  final String format;

  /// Least severe level that is reported.
  final Severity minSeverity;

  /// True when only the help text was requested.
  final bool help;
}

/// Parses [args]; throws a [UsageError] when they are invalid.
CliOptions parseArgs(List<String> args) {
  if (args.isEmpty) {
    throw UsageError('missing command; expected: check <path>');
  }
  if (args.length == 1 && (args[0] == '--help' || args[0] == '-h')) {
    return const CliOptions(path: '', format: 'json', minSeverity: Severity.info, help: true);
  }
  if (args[0] != 'check') {
    throw UsageError('unknown command: ${clip(args[0])}');
  }
  var format = 'json';
  var minSeverity = Severity.info;
  String? path;
  var i = 1;
  while (i < args.length) {
    final arg = args[i];
    if (arg.startsWith('--format') || arg.startsWith('--min-severity')) {
      final name = arg.startsWith('--format') ? '--format' : '--min-severity';
      final String value;
      if (arg.startsWith('$name=')) {
        value = arg.substring(name.length + 1);
        i += 1;
      } else if (arg == name && i + 1 < args.length) {
        value = args[i + 1];
        i += 2;
      } else {
        throw UsageError('$name needs a value');
      }
      if (name == '--format') {
        if (value != 'json' && value != 'md') {
          throw UsageError('--format must be json or md');
        }
        format = value;
      } else {
        final parsed = Severity.parse(value);
        if (parsed == null) {
          throw UsageError('--min-severity must be error, warning or info');
        }
        minSeverity = parsed;
      }
    } else if (arg.startsWith('-')) {
      throw UsageError('unknown option: ${clip(arg)}');
    } else if (path != null) {
      throw UsageError('only one path is accepted');
    } else {
      path = arg;
      i += 1;
    }
  }
  if (path == null) {
    throw UsageError('missing path');
  }
  return CliOptions(path: path, format: format, minSeverity: minSeverity);
}

String _read(File file) {
  try {
    if (file.lengthSync() > maxSourceLength) {
      throw LimitError('file larger than $maxSourceLength characters: ${clip(file.path)}');
    }
    return utf8.decode(file.readAsBytesSync(), allowMalformed: true);
  } on FileSystemException {
    throw UsageError('cannot read ${clip(file.path)}');
  }
}

String _relative(String path, String base) {
  final rel = path.replaceAll('\\', '/');
  final prefix = base.replaceAll('\\', '/');
  return rel.startsWith('$prefix/') ? rel.substring(prefix.length + 1) : rel;
}

bool _skipped(String rel) {
  return rel.split('/').any((segment) => segment.startsWith('.') || segment == 'build');
}

/// Reviews a `.dart` file or every `.dart` file below a directory.
///
/// Hidden folders and `build` folders are skipped. Throws a [UsageError] for a missing path, a non-`.dart` file
/// or a directory without `.dart` files, and a [LimitError] when a size limit is exceeded.
List<Finding> reviewPath(String path) {
  final type = FileSystemEntity.typeSync(path);
  if (type == FileSystemEntityType.file) {
    if (!path.endsWith('.dart')) {
      throw UsageError('not a .dart file: ${clip(path)}');
    }
    return analyzeSource(_read(File(path)), file: path);
  }
  if (type != FileSystemEntityType.directory) {
    throw UsageError('path not found: ${clip(path)}');
  }
  final base = path.length > 1 && path.endsWith('/') ? path.substring(0, path.length - 1) : path;
  final files = <String, File>{};
  for (final entity in Directory(path).listSync(recursive: true, followLinks: false)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    final rel = _relative(entity.path, base);
    if (_skipped(rel)) {
      continue;
    }
    files[rel] = entity;
    if (files.length > maxFiles) {
      throw LimitError('more than $maxFiles .dart files');
    }
  }
  if (files.isEmpty) {
    throw UsageError('no .dart files found under ${clip(path)}');
  }
  final names = files.keys.toList()..sort();
  final result = <Finding>[];
  for (final name in names) {
    result.addAll(analyzeSource(_read(files[name]!), file: name));
  }
  return result;
}

Map<String, int> _counts(List<Finding> findings) {
  return <String, int>{
    for (final severity in Severity.values) severity.name: findings.where((f) => f.severity == severity).length,
  };
}

/// Renders [findings] as indented JSON with a trailing newline.
String renderJson(List<Finding> findings) {
  final document = <String, Object>{
    'tool': 'flutter-review',
    'version': toolVersion,
    'summary': <String, Object>{'total': findings.length, ..._counts(findings)},
    'findings': <Object>[for (final finding in findings) finding.toJson()],
  };
  const encoder = JsonEncoder.withIndent('  ');
  return '${encoder.convert(document)}\n';
}

/// Renders [findings] as a Markdown report.
String renderMarkdown(List<Finding> findings) {
  final counts = _counts(findings);
  final buffer = StringBuffer('# flutter-review report\n\n');
  if (findings.isEmpty) {
    buffer.write('No findings.\n');
    return buffer.toString();
  }
  buffer.write(
    'Findings: ${findings.length} (error: ${counts['error']}, '
    'warning: ${counts['warning']}, info: ${counts['info']})\n\n',
  );
  for (final f in findings) {
    buffer.write('- **${f.rule}** [${f.severity.name}] `${f.file}:${f.line}` ${f.message}\n');
  }
  return buffer.toString();
}

/// Runs the command line with [args], writing the report to [out] and errors to [err].
///
/// Returns the exit code: 0 without findings, 1 with findings, 2 on a usage error.
int runCli(List<String> args, StringSink out, StringSink err) {
  try {
    final options = parseArgs(args);
    if (options.help) {
      out.write(usageText);
      return 0;
    }
    final shown = <Finding>[
      for (final f in reviewPath(options.path))
        if (f.severity.index <= options.minSeverity.index) f,
    ];
    out.write(options.format == 'md' ? renderMarkdown(shown) : renderJson(shown));
    return shown.isEmpty ? 0 : 1;
  } on FlutterReviewError catch (error) {
    err.writeln('flutter-review: ${clip('${error.message}')}');
    err.write(usageText);
    return 2;
  }
}
