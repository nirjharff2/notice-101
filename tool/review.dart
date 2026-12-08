import 'dart:convert';
import 'dart:io';

/// Small, reproducible project policy checks. This is not a semantic security
/// audit or a replacement for independent code review.
void main() {
  final review = ProjectReview();
  review.run();
}

class ProjectReview {
  final List<Map<String, String>> issues = [];
  final Map<String, int> counts = {};
  final Map<String, String> sources = {};

  void run() {
    try {
      collectSources();
      checkArchitecture();
      checkTranslations();
      checkFixture();
      checkStack();
      checkRepositoryPolicy();
    } on Object catch (error) {
      fail('review', '.', 'Review could not complete: $error');
    }
    writeReport();
    if (issues.isNotEmpty) exitCode = 1;
  }

  void fail(String rule, String path, String message) {
    issues.add({'rule': rule, 'file': path, 'message': message});
  }

  void collectSources() {
    final directory = Directory('lib');
    if (!directory.existsSync()) {
      fail('structure', 'lib', 'Application source directory is missing.');
      return;
    }
    for (final file
        in directory
            .listSync(recursive: true, followLinks: false)
            .whereType<File>()) {
      final path = slash(file.path);
      if (!path.endsWith('.dart') || isGenerated(path)) continue;
      sources[path] = file.readAsStringSync();
    }
    counts['handwritten_dart_files'] = sources.length;
  }

  void checkArchitecture() {
    final directives = RegExp(r'''(?:import|export)\s+['"]([^'"]+)['"]''');
    final features = <String, Set<String>>{};
    for (final entry in sources.entries) {
      final segments = entry.key.split('/');
      final featureIndex = segments.indexOf('features');
      if (featureIndex < 0 || segments.length <= featureIndex + 3) continue;
      final feature = segments[featureIndex + 1];
      final layer = segments[featureIndex + 2];
      features.putIfAbsent(feature, () => {}).add(layer);
      if (!{'data', 'domain', 'presentation'}.contains(layer)) {
        fail(
          'architecture',
          entry.key,
          'Feature source must be in data, domain, or presentation.',
        );
      }
      for (final directive in directives.allMatches(entry.value)) {
        final uri = directive.group(1)!;
        final resolved = uri.startsWith('package:')
            ? uri
            : File(entry.key).absolute.uri.resolve(uri).path;
        if (layer == 'presentation' && resolved.contains('/data/')) {
          fail(
            'architecture',
            entry.key,
            'Presentation must depend on domain/providers, not the data layer.',
          );
        }
        if (layer == 'domain' &&
            (resolved.contains('/data/') ||
                resolved.contains('/presentation/'))) {
          fail(
            'architecture',
            entry.key,
            'Domain must not import data or presentation.',
          );
        }
      }
    }
    if (features.isEmpty) {
      fail('architecture', 'lib/features', 'No feature modules were found.');
    }
    for (final entry in features.entries) {
      for (final layer in ['data', 'domain', 'presentation']) {
        if (!entry.value.contains(layer)) {
          fail(
            'architecture',
            'lib/features/${entry.key}',
            'Feature has no $layer source.',
          );
        }
      }
    }
    counts['features'] = features.length;
  }

  List<File> jsonAssets() {
    final directory = Directory('assets');
    if (!directory.existsSync()) return [];
    return directory
        .listSync(recursive: true, followLinks: false)
        .whereType<File>()
        .where((file) => file.path.endsWith('.json'))
        .toList();
  }

  void checkTranslations() {
    final locales = <String, Map<String, String>>{};
    for (final locale in ['en', 'bn']) {
      final files = jsonAssets()
          .where((file) => slash(file.path).endsWith('/$locale.json'))
          .toList();
      if (files.length != 1) {
        fail(
          'localization',
          'assets',
          'Expected one $locale.json translation asset; found ${files.length}.',
        );
        continue;
      }
      final decoded = jsonDecode(files.single.readAsStringSync());
      if (decoded is! Map<String, dynamic>) {
        fail(
          'localization',
          files.single.path,
          'Locale must be a JSON object.',
        );
        continue;
      }
      final values = <String, String>{};
      flattenTranslation(decoded, '', values, files.single.path);
      locales[locale] = values;
    }
    final english = locales['en'];
    final bangla = locales['bn'];
    if (english == null || bangla == null) return;
    final keys = {...english.keys, ...bangla.keys};
    for (final key in keys) {
      if (!english.containsKey(key) || !bangla.containsKey(key)) {
        fail('localization', 'assets', 'Missing locale counterpart for $key.');
      } else if (!sameSet(
        placeholders(english[key]!),
        placeholders(bangla[key]!),
      )) {
        fail('localization', 'assets', 'Placeholder mismatch for $key.');
      }
    }
    final keyPatterns = [
      RegExp(r'''['"]([A-Za-z0-9_.-]+)['"]\s*\.\s*(?:tr|plural|gender)\s*\('''),
      RegExp(r'''\b(?:tr|plural)\s*\(\s*['"]([A-Za-z0-9_.-]+)['"]'''),
    ];
    var references = 0;
    for (final entry in sources.entries) {
      for (final pattern in keyPatterns) {
        for (final match in pattern.allMatches(entry.value)) {
          references++;
          final key = match.group(1)!;
          if (!english.containsKey(key) &&
              !english.keys.any((candidate) => candidate.startsWith('$key.'))) {
            fail('localization', entry.key, 'Unknown translation key: $key.');
          }
        }
      }
      if (!entry.key.contains('/presentation/')) continue;
      final literalText = RegExp(
        r'''\bText\s*\(\s*['"]([^'"\r\n]+)['"]\s*[,)]''',
      );
      for (final match in literalText.allMatches(entry.value)) {
        if (!match.group(1)!.contains(r'$')) {
          fail(
            'localization',
            entry.key,
            'A Text widget contains an untranslated string literal.',
          );
        }
      }
      final literalLabel = RegExp(
        r'''\b(?:tooltip|semanticLabel|hintText|helperText|errorText|labelText)\s*:\s*['"]([^'"\r\n]+)['"]\s*[,)]''',
      );
      if (literalLabel.hasMatch(entry.value)) {
        fail(
          'localization',
          entry.key,
          'A tooltip, semantics label, or input label is not localized.',
        );
      }
    }
    if (references == 0) {
      fail(
        'localization',
        'lib',
        'No literal localization lookups were found.',
      );
    }
    counts['translation_keys_per_locale'] = english.length;
    counts['literal_translation_references'] = references;
  }

  void flattenTranslation(
    Map<String, dynamic> object,
    String prefix,
    Map<String, String> result,
    String file,
  ) {
    for (final entry in object.entries) {
      final key = prefix.isEmpty ? entry.key : '$prefix.${entry.key}';
      final value = entry.value;
      if (value is Map<String, dynamic>) {
        flattenTranslation(value, key, result, file);
      } else if (value is String && value.trim().isNotEmpty) {
        result[key] = value;
      } else {
        fail(
          'localization',
          file,
          '$key must be a nonempty translated string.',
        );
      }
    }
  }

  Set<String> placeholders(String value) =>
      RegExp(r'\{([^{}]+)\}')
          .allMatches(value)
          .map((match) => match.group(1)!)
          .toSet();

  void checkFixture() {
    final candidates = <(String, List<dynamic>)>[];
    for (final file in jsonAssets()) {
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is Map<String, dynamic> && decoded['notices'] is List) {
        candidates.add((slash(file.path), decoded['notices'] as List<dynamic>));
      }
    }
    if (candidates.length != 1) {
      fail('fixture', 'assets', 'Expected one mock JSON with a notices array.');
      return;
    }
    final (path, notices) = candidates.single;
    if (notices.length != 12) {
      fail(
        'fixture',
        path,
        'Expected twelve notices; found ${notices.length}.',
      );
    }
    final ids = <String>{};
    for (var index = 0; index < notices.length; index++) {
      final value = notices[index];
      if (value is! Map<String, dynamic>) {
        fail('fixture', path, 'Notice $index must be an object.');
        continue;
      }
      final id = value['id'];
      if (id is! String ||
          !RegExp(r'^n_[0-9]{3}$').hasMatch(id) ||
          !ids.add(id)) {
        fail('fixture', path, 'Notice $index has an invalid or duplicate ID.');
      }
      for (final field in ['title_en', 'body_en', 'title_bn', 'body_bn']) {
        final text = value[field];
        if (text is! String || text.trim().isEmpty) {
          fail('fixture', path, 'Notice $index needs a nonempty $field.');
        } else if (field.endsWith('_bn') &&
            !RegExp(r'[\u0980-\u09FF]').hasMatch(text)) {
          fail(
            'fixture',
            path,
            'Notice $index $field contains no Bangla text.',
          );
        }
      }
      final category = value['category'];
      if (category is! String ||
          !RegExp(r'^[a-z][a-z_]*$').hasMatch(category)) {
        fail('fixture', path, 'Notice $index has an invalid category.');
      }
      if (value['is_read'] is! bool) {
        fail('fixture', path, 'Notice $index is_read must be a boolean.');
      }
      final time = value['published_at'];
      if (time is! String ||
          !RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d$').hasMatch(time)) {
        fail('fixture', path, 'Notice $index needs a valid HH:mm:ss time.');
      }
      final attachment = value['attachment_url'];
      if (attachment != null) {
        final uri = attachment is String ? Uri.tryParse(attachment) : null;
        if (uri == null ||
            uri.scheme != 'https' ||
            uri.host.isEmpty ||
            uri.userInfo.isNotEmpty) {
          fail(
            'fixture',
            path,
            'Notice $index attachment must be an HTTPS URL.',
          );
        }
      }
    }
    counts['mock_notices'] = notices.length;
  }

  void checkStack() {
    final file = File('pubspec.yaml');
    if (!file.existsSync()) {
      fail('stack', 'pubspec.yaml', 'Dependency manifest is missing.');
      return;
    }
    final manifest = file.readAsStringSync();
    final allSource = sources.values.join('\n');
    const packages = {
      'flutter_riverpod': 'flutter_riverpod',
      'riverpod_annotation': 'riverpod_annotation',
      'go_router': 'go_router',
      'dio': 'dio',
      'freezed_annotation': 'freezed_annotation',
      'easy_localization': 'easy_localization',
    };
    for (final entry in packages.entries) {
      if (!RegExp('^  ${entry.key}:', multiLine: true).hasMatch(manifest)) {
        fail(
          'stack',
          'pubspec.yaml',
          'Required dependency ${entry.key} missing.',
        );
      }
      if (!allSource.contains('package:${entry.value}/')) {
        fail('stack', 'lib', '${entry.value} is declared but not imported.');
      }
    }
    for (final generator in ['build_runner', 'riverpod_generator', 'freezed']) {
      if (!RegExp('^  $generator:', multiLine: true).hasMatch(manifest)) {
        fail('stack', 'pubspec.yaml', 'Required generator $generator missing.');
      }
    }
    if (!RegExp(r'@(?:riverpod|Riverpod)\b').hasMatch(allSource)) {
      fail('stack', 'lib', 'No Riverpod code-generation annotation found.');
    }
    if (!RegExp(r'@(?:freezed|Freezed)\b').hasMatch(allSource)) {
      fail('stack', 'lib', 'No Freezed annotation found.');
    }
    if (!allSource.contains('GoRouter(')) {
      fail('stack', 'lib', 'No GoRouter construction found.');
    }
    if (!File('pubspec.lock').existsSync()) {
      fail(
        'dependencies',
        'pubspec.lock',
        'Commit the reproducible app lockfile.',
      );
    }
    final sdk = File('.flutter-version');
    if (!sdk.existsSync() ||
        !RegExp(r'^\d+\.\d+\.\d+$').hasMatch(sdk.readAsStringSync().trim())) {
      fail('sdk', '.flutter-version', 'Pin one exact stable Flutter version.');
    }
  }

  void checkRepositoryPolicy() {
    final listing = Process.runSync('git', [
      'ls-files',
      '-z',
      '--cached',
      '--others',
      '--exclude-standard',
    ]);
    if (listing.exitCode != 0) {
      fail('repository', '.', 'Run review from the root of a Git checkout.');
      return;
    }
    final files = (listing.stdout as String)
        .split('\u0000')
        .where((path) => path.isNotEmpty)
        .toSet();
    final forbiddenNames = RegExp(
      r'(^|/)(\.env(?:\..+)?|id_rsa|id_ed25519|google-services\.json|GoogleService-Info\.plist)$',
    );
    final forbiddenExtensions = RegExp(r'\.(?:p12|pfx|jks|keystore|pem)$');
    final secretPatterns = [
      RegExp(r'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----'),
      RegExp(r'\bAKIA[A-Z0-9]{16}\b'),
      RegExp(r'\bgh[pousr]_[A-Za-z0-9]{30,}\b'),
      RegExp(r'\bgithub_pat_[A-Za-z0-9_]{40,}\b'),
      RegExp(r'\bsk-(?:proj-)?[A-Za-z0-9_-]{32,}\b'),
    ];
    const textExtensions = {
      '.dart',
      '.yaml',
      '.yml',
      '.json',
      '.md',
      '.sh',
      '.html',
      '.js',
      '.ts',
      '.xml',
      '.gradle',
      '.kts',
      '.properties',
      '.txt',
    };
    for (final path in files) {
      if ((forbiddenNames.hasMatch(path) && !path.endsWith('.env.example')) ||
          forbiddenExtensions.hasMatch(path)) {
        fail('secrets', path, 'Credential/config file must not be published.');
      }
      final file = File(path);
      if (!file.existsSync() || file.lengthSync() > 2 * 1024 * 1024) continue;
      if (!textExtensions.any(path.endsWith)) continue;
      final text = file.readAsStringSync();
      if (secretPatterns.any((pattern) => pattern.hasMatch(text))) {
        fail('secrets', path, 'A known credential pattern was detected.');
      }
      if (path.startsWith('.github/workflows/')) {
        for (final match in RegExp(r'uses:\s*([^\s#]+)').allMatches(text)) {
          final action = match.group(1)!;
          if (!action.startsWith('./') &&
              !RegExp(r'@[a-f0-9]{40}$').hasMatch(action)) {
            fail(
              'actions',
              path,
              'External actions must be pinned to full SHAs.',
            );
          }
        }
        if (text.contains('pull_request_target:')) {
          fail(
            'actions',
            path,
            'Untrusted PR code must not use elevated triggers.',
          );
        }
      }
    }
    counts['repository_files_checked'] = files.length;
  }

  void writeReport() {
    final passed = issues.isEmpty;
    final result = {
      'passed': passed,
      'checks': counts,
      'issues': issues,
      'scope': 'Deterministic project policy checks; not a security audit.',
    };
    final summary = StringBuffer()
      ..writeln('# Automated project review')
      ..writeln()
      ..writeln('${passed ? 'PASS' : 'FAIL'}: ${issues.length} findings.')
      ..writeln()
      ..writeln('| Inventory | Count |')
      ..writeln('| --- | ---: |');
    for (final entry in counts.entries) {
      summary.writeln('| ${entry.key.replaceAll('_', ' ')} | ${entry.value} |');
    }
    if (issues.isNotEmpty) {
      summary
        ..writeln()
        ..writeln('## Findings')
        ..writeln();
      for (final issue in issues) {
        summary.writeln(
          '- **${issue['rule']}** in `${issue['file']}`: ${issue['message']}',
        );
      }
    }
    summary
      ..writeln()
      ..writeln(
        'These checks cover explicit project rules. They do not replace '
        'behavior tests, visual verification, or independent code review.',
      );
    Directory('build/reports').createSync(recursive: true);
    File('build/reports/review.json').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(result)}\n',
    );
    File('build/reports/review.md').writeAsStringSync(summary.toString());
    final githubSummary = Platform.environment['GITHUB_STEP_SUMMARY'];
    if (githubSummary != null) {
      File(githubSummary)
          .writeAsStringSync('${summary.toString()}\n', mode: FileMode.append);
    }
    stdout.write(summary);
  }
}

bool sameSet(Set<String> first, Set<String> second) =>
    first.length == second.length && first.containsAll(second);

bool isGenerated(String path) =>
    path.endsWith('.g.dart') || path.endsWith('.freezed.dart');

String slash(String path) => path.replaceAll('\\', '/');
