import 'dart:convert';
import 'dart:io';

/// Enforces executable-line coverage of handwritten data and controller code.
/// Generated adapters/models and presentation layout are deliberately excluded.
void main(List<String> arguments) {
  final reportPath = arguments.isEmpty ? 'coverage/lcov.info' : arguments.first;
  final threshold = arguments.length > 1 ? double.tryParse(arguments[1]) : 80.0;
  if (threshold == null || threshold < 0 || threshold > 100) {
    stderr.writeln('Coverage threshold must be a number from 0 to 100.');
    exitCode = 2;
    return;
  }
  final file = File(reportPath);
  if (!file.existsSync()) {
    stderr.writeln('Coverage report missing: $reportPath');
    exitCode = 1;
    return;
  }

  final scope = Directory('lib/features')
      .listSync(recursive: true, followLinks: false)
      .whereType<File>()
      .map((file) => normalize(file.path))
      .where(isCoreSource)
      .toSet();
  if (scope.isEmpty ||
      !scope.any((path) => path.contains('/data/')) ||
      !scope.any((path) => path.endsWith('_controller.dart'))) {
    stderr.writeln('Coverage scope must contain data and controller source.');
    exitCode = 1;
    return;
  }

  final lineHits = <String, Map<int, int>>{};
  String? current;
  try {
    for (final line in file.readAsLinesSync()) {
      if (line.startsWith('SF:')) {
        final path = normalize(line.substring(3));
        current = scope.contains(path) ? path : null;
        if (current != null) lineHits.putIfAbsent(current, () => {});
      } else if (line.startsWith('DA:') && current != null) {
        final fields = line.substring(3).split(',');
        final number = int.parse(fields[0]);
        final hits = int.parse(fields[1]);
        if (number < 1 || hits < 0) {
          throw const FormatException('Invalid coverage line record.');
        }
        final lines = lineHits[current]!;
        lines[number] = (lines[number] ?? 0) + hits;
      } else if (line == 'end_of_record') {
        current = null;
      }
    }
  } on Object catch (error) {
    stderr.writeln('Cannot parse LCOV data: $error');
    exitCode = 1;
    return;
  }

  final missing = scope.where((path) => (lineHits[path] ?? {}).isEmpty).toList()
    ..sort();
  final rows = <Map<String, Object>>[];
  var found = 0;
  var hit = 0;
  final paths = scope.toList()..sort();
  for (final path in paths) {
    final lines = lineHits[path] ?? {};
    final covered = lines.values.where((count) => count > 0).length;
    found += lines.length;
    hit += covered;
    rows.add({'file': path, 'covered': covered, 'lines': lines.length});
  }
  final percent = found == 0 ? 0.0 : hit * 100.0 / found;
  final passed = missing.isEmpty && found > 0 && percent >= threshold;
  final result = {
    'passed': passed,
    'threshold': threshold,
    'percent': percent,
    'covered': hit,
    'lines': found,
    'missing_sources': missing,
    'files': rows,
  };
  final summary = StringBuffer()
    ..writeln('# Core coverage')
    ..writeln()
    ..writeln(
      '${passed ? 'PASS' : 'FAIL'}: ${percent.toStringAsFixed(2)}% '
      '($hit/$found lines); required ${threshold.toStringAsFixed(0)}%.',
    )
    ..writeln()
    ..writeln('| Source | Covered | Executable lines |')
    ..writeln('| --- | ---: | ---: |');
  for (final row in rows) {
    summary.writeln(
      '| `${row['file']}` | ${row['covered']} | ${row['lines']} |',
    );
  }
  if (missing.isNotEmpty) {
    summary
      ..writeln()
      ..writeln(
        'These core files are missing executable-line coverage records:',
      );
    for (final path in missing) {
      summary.writeln('- `$path`');
    }
  }
  Directory('build/reports').createSync(recursive: true);
  File('build/reports/coverage.json').writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(result)}\n',
  );
  File('build/reports/coverage.md').writeAsStringSync(summary.toString());
  final githubSummary = Platform.environment['GITHUB_STEP_SUMMARY'];
  if (githubSummary != null) {
    File(githubSummary)
        .writeAsStringSync('${summary.toString()}\n', mode: FileMode.append);
  }
  stdout.write(summary);
  if (!passed) exitCode = 1;
}

bool isCoreSource(String path) =>
    path.startsWith('lib/features/') &&
    path.endsWith('.dart') &&
    !path.endsWith('.g.dart') &&
    !path.endsWith('.freezed.dart') &&
    (path.contains('/data/') || path.endsWith('_controller.dart'));

String normalize(String path) {
  final normalized = path.replaceAll('\\', '/');
  final root = '${Directory.current.absolute.path.replaceAll('\\', '/')}/';
  return normalized.startsWith(root)
      ? normalized.substring(root.length)
      : normalized.replaceFirst(RegExp(r'^\./'), '');
}
