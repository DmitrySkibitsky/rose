import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// lib/ui becomes the shared rose_ui package
/// (docs/architecture/006-app-family.md#packages), so it may import only
/// Dart, Flutter, material_ui and itself.
void main() {
  const allowedPackages = ['dart:', 'package:flutter/', 'package:material_ui/'];
  const bridge = 'ui_strings.dart';
  final directive = RegExp(
    r"""^(?:import|export)\s+'([^']+)'""",
    multiLine: true,
  );

  test('lib/ui imports nothing of the app but through its strings bridge', () {
    final outside = <String>[];
    final files = Directory('lib/ui')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      if (p.basename(file.path) == bridge) continue;
      for (final match in directive.allMatches(file.readAsStringSync())) {
        final uri = match[1]!;
        if (allowedPackages.any(uri.startsWith)) continue;
        final target = p.normalize(p.join(p.dirname(file.path), uri));
        if (!uri.contains(':') && p.isWithin('lib/ui', target)) continue;
        outside.add('${file.path}: $uri');
      }
    }
    expect(outside, isEmpty);
  });
}
