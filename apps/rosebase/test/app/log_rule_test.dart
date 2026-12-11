// A log message is a string literal: what varies goes into typed fields,
// so that nothing a user typed or a database returned reaches the log
// (docs/architecture/007-diagnostics.md#privacy). The rule holds for the
// whole repository, so the test reads the sources of every app and package.
//
// The sources are the same on every platform; the test names them by POSIX paths.
@TestOn('!windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final root = Directory.current.parent.parent;
  final sources = [
    for (final dir in ['apps', 'packages'])
      for (final package in Directory('${root.path}/$dir').listSync())
        if (Directory('${package.path}/lib').existsSync())
          ...Directory('${package.path}/lib')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart')),
  ];
  final call = RegExp(r'(?<![\w.])Log\.(info|warning|error)\(');
  final literal = RegExp(r'''^\s*('[^'$\\\n]*'|"[^"$\\\n]*")\s*[,)]''');

  test('the rule reads the calls', () {
    expect(
      sources.where((f) => call.hasMatch(f.readAsStringSync())),
      contains(
        isA<File>().having(
          (f) => f.path,
          'path',
          endsWith('/apps/rosebase/lib/drivers/worker/worker_protocol.dart'),
        ),
      ),
    );
  });

  test('every log message is a plain string literal', () {
    final found = <String>[];
    for (final file in sources) {
      final source = file.readAsStringSync();
      for (final match in call.allMatches(source)) {
        if (!literal.hasMatch(source.substring(match.end))) {
          final line = '\n'.allMatches(source.substring(0, match.start)).length;
          found.add('${file.path}:${line + 1}');
        }
      }
    }
    expect(found, isEmpty);
  });
}
