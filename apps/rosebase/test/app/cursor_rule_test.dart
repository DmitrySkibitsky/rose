// Everything that acts on a click shows the hand. Material leaves the arrow
// over its widgets on the desktop (`WidgetStateMouseCursor.adaptiveClickable`);
// the theme gives its buttons, checkboxes and switches the hand
// (`appTheme`), and every InkWell names its cursor
// (docs/architecture/004-interface.md#visual-style). The rule holds for the
// whole repository, so the test reads the sources of every app and package.
@TestOn('!windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Where [source]'s call that opens at [open] closes, skipping strings and
/// comments.
int _closeOf(String source, int open) {
  var depth = 0;
  for (var i = open; i < source.length; i++) {
    if (source.startsWith('//', i)) {
      i = source.indexOf('\n', i);
      if (i < 0) break;
      continue;
    }
    final c = source[i];
    if (c == "'" || c == '"') {
      i++;
      while (i < source.length && source[i] != c) {
        if (source[i] == r'\') i++;
        i++;
      }
      continue;
    }
    if (c == '(') depth++;
    if (c == ')' && --depth == 0) return i;
  }
  throw StateError('no closing parenthesis');
}

void main() {
  final root = Directory.current.parent.parent;
  final sources = [
    for (final dir in ['apps', 'packages'])
      for (final package in Directory('${root.path}/$dir').listSync())
        if (Directory('${package.path}/lib').existsSync())
          ...Directory('${package.path}/lib')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))
              .where((f) => !f.path.contains('/l10n/')),
  ];

  test('every InkWell shows the hand', () {
    final missing = <String>[];
    for (final file in sources) {
      final source = file.readAsStringSync();
      for (final match in RegExp(r'(?<![\w.])InkWell\(').allMatches(source)) {
        final open = match.end - 1;
        final call = source.substring(open, _closeOf(source, open));
        if (!call.contains('mouseCursor:')) {
          final line = '\n'.allMatches(source.substring(0, open)).length + 1;
          missing.add('${file.path}:$line');
        }
      }
    }
    expect(missing, isEmpty);
  });
}
