import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override, ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/state/connection_providers.dart';
import 'package:rosebase/storage/secret_store.dart';

/// Completes once [done] holds, checking it each time one of [watched]
/// changes, instead of polling on a timer. [timeout] only guards against a
/// test that would hang.
///
/// A state is taken once the work it ends has settled: a query's state says
/// it finished before its stream is done, so [done] must still hold on the
/// next turn of the event loop.
Future<void> until(
  ProviderContainer container,
  Iterable<ProviderListenable<Object?>> watched,
  bool Function() done, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final reached = Completer<void>();
  void check() {
    if (reached.isCompleted || !done()) return;
    Timer.run(() {
      if (!reached.isCompleted && done()) reached.complete();
    });
  }

  final subscriptions = [
    for (final provider in watched)
      container.listen(provider, (_, _) => check()),
  ];
  check();
  try {
    await reached.future.timeout(
      timeout,
      onTimeout: () => fail('timed out waiting for a state'),
    );
  } finally {
    for (final subscription in subscriptions) {
      subscription.close();
    }
  }
}

/// Real connections opened through [override], to close and wait for in
/// a test's tear-down: disposing a container closes them without waiting,
/// and a worker may still hold a file the test then deletes.
final class OpenedConnections(
  final SecretStore _secrets, {

  /// What the opened connections are wrapped in, such as a
  /// `LosingConnection`.
  final DatabaseConnection Function(DatabaseConnection opened)? wrap,
}) {
  final _opened = <DatabaseConnection>[];

  Override get override => connectionOpenerProvider.overrideWithValue((
    profile, {
    password,
    sshSecret,
  }) async {
    final opened = await openConnection(
      profile,
      secrets: _secrets,
      password: password,
    );
    _opened.add(opened);
    return wrap?.call(opened) ?? opened;
  });

  Future<void> closeAll() async {
    await Future.wait([for (final c in _opened) c.close()]);
    _opened.clear();
  }
}

/// Completes once [check] holds, asking again every [interval]: for state
/// outside the test's process that nothing reports, such as the queries a
/// database server is running. [timeout] only guards against a hang.
Future<void> untilChecked(
  Future<bool> Function() check, {
  Duration interval = const Duration(milliseconds: 20),
  Duration timeout = const Duration(seconds: 10),
}) async {
  final watch = Stopwatch()..start();
  while (!await check()) {
    if (watch.elapsed > timeout) fail('timed out waiting for a state');
    await Future<void>.delayed(interval);
  }
}
