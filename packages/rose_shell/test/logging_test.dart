import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rose_shell/rose_shell.dart';

void main() {
  final support = Directory('/data/rosebase');

  test('on Linux the log is in the XDG state directory', () {
    expect(
      logDirectory(
        'rosebase',
        support,
        environment: {'XDG_STATE_HOME': '/state', 'HOME': '/home/u'},
      ).path,
      '/state/rosebase/logs',
    );
  }, skip: !Platform.isLinux);

  test('without XDG_STATE_HOME, or with a relative one, under HOME', () {
    for (final env in [
      {'HOME': '/home/u'},
      {'XDG_STATE_HOME': 'state', 'HOME': '/home/u'},
    ]) {
      expect(
        logDirectory('rosebase', support, environment: env).path,
        '/home/u/.local/state/rosebase/logs',
      );
    }
  }, skip: !Platform.isLinux);
}
