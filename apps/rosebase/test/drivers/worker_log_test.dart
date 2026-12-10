import 'dart:async';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:rose_log/rose_log.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/worker/worker_connection.dart';
import 'package:rosebase/drivers/worker/worker_protocol.dart';

const _secret = "password=hunter2 SELECT * FROM users WHERE name = 'Ann'";

/// Logs once it has opened, and exits on [CloseCommand].
void _logsOnOpen((SendPort, String) message) {
  final commands = ReceivePort();
  message.$1.send(OpenedReply(commands.sendPort));
  Log.info('worker opened');
  commands.listen((command) {
    if (command is CloseCommand) commands.close();
  });
}

/// Opens, then dies on the first query with an error that quotes it.
void _crashesOnQuery((SendPort, String) message) {
  final commands = ReceivePort();
  message.$1.send(OpenedReply(commands.sendPort));
  commands.listen((command) {
    if (command is ExecuteCommand) throw StateError(command.sql);
  });
}

class _TestConnection(super._worker) extends WorkerConnection {
  this {
    attach();
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _quick = Timeout(Duration(seconds: 10));

void main() {
  final records = <LogRecord>[];
  final logged = StreamController<LogRecord>.broadcast();

  setUpAll(Log.listenToIsolates);

  setUp(() {
    records.clear();
    Log.sink = (record) {
      records.add(record);
      logged.add(record);
    };
  });

  tearDown(() => Log.sink = null);

  Iterable<String?> textOf(LogRecord r) => [
    r.message,
    r.errorType,
    r.stack,
    for (final value in r.fields.values) value.text,
  ];

  test("a worker's records reach the log", () async {
    final opened = logged.stream.first;
    final worker = await WorkerConnection.spawn(
      _logsOnOpen,
      '',
      debugName: 't',
    );
    expect((await opened).message, 'worker opened');
    await _TestConnection(worker).close();
  }, timeout: _quick);

  test('a worker that dies is logged without its error text', () async {
    final worker = await WorkerConnection.spawn(
      _crashesOnQuery,
      '',
      debugName: 't',
    );
    await expectLater(
      _TestConnection(worker).execute(_secret),
      emitsError(isA<SqlException>()),
    );
    final record = records.single;
    expect(record.level, LogLevel.error);
    expect(record.message, 'database worker stopped');
    expect(record.stack, contains('_crashesOnQuery'));
    for (final text in records.expand(textOf)) {
      expect(text, isNot(contains('hunter2')));
      expect(text, isNot(contains('SELECT')));
    }
  }, timeout: _quick);

  test('an unexpected query failure is logged by its type', () {
    FailedReply.unexpected(1, StateError(_secret), StackTrace.current);
    final record = records.single;
    expect(record.errorType, 'StateError');
    expect(record.stack, isNotNull);
    for (final text in records.expand(textOf)) {
      expect(text, isNot(contains('hunter2')));
    }
  });
}
