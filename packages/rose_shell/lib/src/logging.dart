import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:rose_log/rose_log.dart';

import 'app_version.dart';

/// Opens [app]'s log, writes what the app runs on, and sends to it the
/// records of every isolate and the errors nothing caught
/// (`docs/architecture/007-diagnostics.md`). Call once, before `runApp`.
///
/// [supportDir] is the app's data directory: the log goes there on
/// platforms without a place of their own for logs.
///
/// Returns the log's files, for [appLogProvider].
LogFile startLogging({
  required String app,
  required AppVersion version,
  required Directory supportDir,
}) {
  final file = LogFile.open(logDirectory(app, supportDir), app);
  file.writeText(
    '--- ${Log.clock().toUtc().toIso8601String()} ${version.describe(app)}\n',
  );
  Log.sink = file.write;
  Log.listenToIsolates();
  FlutterError.onError = (details) {
    Log.error(
      'uncaught Flutter error',
      details.exception,
      details.stack ?? StackTrace.empty,
    );
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    Log.error('uncaught error', error, stack);
    // Not handled: the engine still reports it as before.
    return false;
  };
  return file;
}

/// The log [startLogging] opened; none in tests that do not set it.
final appLogProvider = Provider<LogFile?>((ref) => null);

/// Linux keeps logs in the XDG state directory, which a backup or a sync of
/// the data directory leaves out; elsewhere they sit in [supportDir].
Directory logDirectory(
  String app,
  Directory supportDir, {
  Map<String, String>? environment,
}) {
  if (Platform.isLinux) {
    final env = environment ?? Platform.environment;
    final state = switch (env['XDG_STATE_HOME']) {
      final dir? when p.isAbsolute(dir) => dir,
      _ => p.join(env['HOME'] ?? supportDir.path, '.local', 'state'),
    };
    return Directory(p.join(state, app, 'logs'));
  }
  return Directory(p.join(supportDir.path, 'logs'));
}
