import 'dart:io';

/// Fails when line coverage for files under `--prefix` is below `--min`.
///
/// Usage: `dart run tool/check_coverage.dart --min 95 --lcov coverage/lcov.info --prefix lib/`
void main(List<String> args) {
  final min = double.parse(_argValue(args, '--min') ?? '95');
  final lcovPath = _argValue(args, '--lcov') ?? 'coverage/lcov.info';
  final prefix = _argValue(args, '--prefix') ?? 'lib/';

  final file = File(lcovPath);
  if (!file.existsSync()) {
    stderr.writeln('Coverage file not found: $lcovPath');
    exitCode = 1;
    return;
  }

  var linesFound = 0;
  var linesHit = 0;
  var include = false;
  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      final path = line.substring(3).replaceAll('\\', '/');
      include = path.contains('/$prefix') || path.startsWith(prefix);
    } else if (!include) {
      continue;
    } else if (line.startsWith('LF:')) {
      linesFound += int.parse(line.substring(3));
    } else if (line.startsWith('LH:')) {
      linesHit += int.parse(line.substring(3));
    }
  }

  if (linesFound == 0) {
    stderr.writeln('No coverage records found for prefix $prefix');
    exitCode = 1;
    return;
  }

  final percent = (linesHit / linesFound) * 100;
  stdout.writeln(
    'Line coverage for $prefix: ${percent.toStringAsFixed(2)}% '
    '($linesHit/$linesFound)',
  );
  if (percent + 1e-9 < min) {
    stderr.writeln('Coverage ${percent.toStringAsFixed(2)}% is below $min%');
    exitCode = 1;
  }
}

String? _argValue(List<String> args, String flag) {
  for (var i = 0; i < args.length - 1; i++) {
    if (args[i] == flag) {
      return args[i + 1];
    }
  }
  return null;
}
