#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
'dart' 'pub' 'get' '--enforce-lockfile'
'dart' 'run' 'scripts/check.dart'
