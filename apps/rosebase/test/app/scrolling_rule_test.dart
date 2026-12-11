// Every scroll view takes a GlidingScrollController, or the wheel jumps
// (docs/architecture/004-interface.md#scrolling). The rule holds for the
// whole repository, so the test reads the sources of every app and package.
//
// The sources are the same on every platform; the test names them by POSIX paths.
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
              .where((f) => !f.path.endsWith('/gliding_scroll.dart'))
              .where((f) => !f.path.contains('/l10n/')),
  ];

  test('the rule reads the sources', () {
    expect(
      sources.map((f) => f.path),
      contains(endsWith('/apps/rosebase/lib/grid/data_grid.dart')),
    );
  });

  test('no scroll controller is a plain one', () {
    final plain = RegExp(r'(?<![\w.])ScrollController\(');
    final found = [
      for (final file in sources)
        for (final (i, line) in file.readAsLinesSync().indexed)
          if (plain.hasMatch(line)) '${file.path}:${i + 1}',
    ];
    expect(found, isEmpty);
  });

  test('every scroll view takes a controller', () {
    final view = RegExp(
      r'(?<![\w.])(SingleChildScrollView|ListView(\.\w+)?|GridView(\.\w+)?'
      r'|CustomScrollView|Scrollable|TwoDimensionalScrollable)\(',
    );
    // A code editor's own controllers default to plain ones.
    final editor = RegExp(r'(?<![\w.])CodeScrollController\(');
    final found = <String>[];
    for (final file in sources) {
      final source = file.readAsStringSync();
      String at(int offset) =>
          '${file.path}:${'\n'.allMatches(source.substring(0, offset)).length + 1}';
      for (final match in view.allMatches(source)) {
        final args = source.substring(
          match.end,
          _closeOf(source, match.end - 1),
        );
        if (!args.contains('controller:')) found.add(at(match.start));
      }
      for (final match in editor.allMatches(source)) {
        final args = source.substring(
          match.end,
          _closeOf(source, match.end - 1),
        );
        if (!args.contains('verticalScroller:') ||
            !args.contains('horizontalScroller:')) {
          found.add(at(match.start));
        }
      }
    }
    expect(found, isEmpty);
  });
}
