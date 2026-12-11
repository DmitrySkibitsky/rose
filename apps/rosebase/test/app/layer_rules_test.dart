// The layers of rosebase and of the shared look import only what is below
// them (CONTRIBUTING.md#ground-rules, docs/architecture/006-app-family.md):
// the rules are checked on the sources, so that a new import breaks a test
// instead of slipping through review.
//
// The sources are the same on every platform; the test names them by POSIX paths.
@TestOn('!windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final _import = RegExp(r'''^(?:import|export) '([^']+)';''', multiLine: true);

/// Every import of the Dart files under [dir], as `file: uri` with relative
/// URIs resolved to paths under [lib].
List<({String file, String target})> _importsUnder(String lib, String dir) => [
  for (final file
      in Directory(p.join(lib, dir))
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')))
    for (final match in _import.allMatches(file.readAsStringSync()))
      (
        file: p.relative(file.path, from: lib),
        target: switch (match.group(1)!) {
          final uri when uri.startsWith('package:rosebase/') => uri.substring(
            'package:rosebase/'.length,
          ),
          final uri when uri.contains(':') => uri,
          final relative => p.relative(
            p.normalize(p.join(p.dirname(file.path), relative)),
            from: lib,
          ),
        },
      ),
];

List<String> _violations(
  List<({String file, String target})> imports,
  bool Function(String target) forbidden,
) => [
  for (final i in imports)
    if (forbidden(i.target)) '${i.file} imports ${i.target}',
];

void main() {
  final app = p.join(Directory.current.path, 'lib');
  final ui = p.join(
    Directory.current.parent.parent.path,
    'packages/rose_ui/lib',
  );

  final log = p.join(
    Directory.current.parent.parent.path,
    'packages/rose_log/lib',
  );

  bool inLayer(String target, List<String> layers) =>
      layers.any((layer) => target.startsWith('$layer/'));

  test('the rules read the sources', () {
    expect(_importsUnder(app, 'grid'), isNotEmpty);
    expect(_importsUnder(ui, '.'), isNotEmpty);
    expect(_importsUnder(log, '.'), isNotEmpty);
  });

  test('core imports no Flutter', () {
    expect(
      _violations(
        _importsUnder(app, 'core'),
        (t) =>
            t.startsWith('package:flutter') ||
            t.startsWith('package:material_ui') ||
            t == 'dart:ui' ||
            inLayer(t, ['drivers', 'grid', 'state', 'features', 'app']),
      ),
      isEmpty,
    );
  });

  test('the grid knows only the table data, not drivers or app state', () {
    expect(
      _violations(
        _importsUnder(app, 'grid'),
        (t) => inLayer(t, ['drivers', 'state', 'features', 'app', 'storage']),
      ),
      isEmpty,
    );
  });

  test('drivers import no interface or app state', () {
    expect(
      _violations(
        _importsUnder(app, 'drivers'),
        (t) =>
            t.startsWith('package:flutter/') ||
            t.startsWith('package:material_ui') ||
            inLayer(t, ['grid', 'state', 'features', 'app']),
      ),
      isEmpty,
    );
  });

  test('state never imports features', () {
    expect(
      _violations(
        _importsUnder(app, 'state'),
        (t) => inLayer(t, ['features', 'app']),
      ),
      isEmpty,
    );
  });

  test('the log imports no Flutter, so that every isolate can write it', () {
    expect(
      _violations(
        _importsUnder(log, '.'),
        (t) => t.startsWith('package:') && !t.startsWith('package:path/'),
      ),
      isEmpty,
    );
  });

  test('the shared look depends only on Flutter, material_ui and intl', () {
    expect(
      _violations(
        _importsUnder(ui, '.'),
        (t) =>
            t.startsWith('package:') &&
            !t.startsWith('package:flutter/') &&
            // The SDK's localizations, which its generated l10n imports.
            !t.startsWith('package:flutter_localizations/') &&
            !t.startsWith('package:material_ui/') &&
            !t.startsWith('package:intl/') &&
            !t.startsWith('package:rose_ui/'),
      ),
      isEmpty,
    );
  });
}
