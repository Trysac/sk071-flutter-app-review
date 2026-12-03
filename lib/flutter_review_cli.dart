import 'dart:io';

import 'src/cli.dart';

/// Command line entry point: `dart run lib/flutter_review_cli.dart check <path>`.
void main(List<String> args) {
  exitCode = runCli(args, stdout, stderr);
}
