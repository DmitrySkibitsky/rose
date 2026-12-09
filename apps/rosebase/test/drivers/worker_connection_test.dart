import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/worker/worker_connection.dart';
import 'package:rosebase/drivers/worker/worker_protocol.dart';

void _throwsOnStart((SendPort, String) message) => throw StateError(message.$2);

void _returnsWithoutReply((SendPort, String) message) {}

/// Opens, then dies on the first query with an error nobody catches.
void _crashesOnQuery((SendPort, String) message) {
  final (replies, text) = message;
  final commands = ReceivePort();
  replies.send(OpenedReply(commands.sendPort));
  commands.listen((command) {
    if (command is ExecuteCommand) throw StateError(text);
    if (command is CloseCommand) commands.close();
  });
}

/// Opens and exits on [CloseCommand], like the drivers' workers.
void _closesOnRequest((SendPort, String) message) {
  final commands = ReceivePort();
  message.$1.send(OpenedReply(commands.sendPort));
  commands.listen((command) {
    if (command is CloseCommand) commands.close();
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
  test('spawn fails with the error of an entry point that throws', () async {
    await expectLater(
      WorkerConnection.spawn(_throwsOnStart, 'no library', debugName: 't'),
      throwsA(
        isA<SqlException>().having(
          (e) => e.message,
          'message',
          contains('no library'),
        ),
      ),
    );
  }, timeout: _quick);

  test('spawn fails when the worker exits without opening', () async {
    await expectLater(
      WorkerConnection.spawn(_returnsWithoutReply, '', debugName: 't'),
      throwsA(isA<SqlException>()),
    );
  }, timeout: _quick);

  test('a worker that dies during a query ends it with its error', () async {
    final worker = await WorkerConnection.spawn(
      _crashesOnQuery,
      'broken pipe',
      debugName: 't',
    );
    final connection = _TestConnection(worker);
    await expectLater(
      connection.execute('select 1'),
      emitsError(
        isA<SqlException>().having(
          (e) => e.message,
          'message',
          contains('broken pipe'),
        ),
      ),
    );
    expect(connection.isClosed, isTrue);
  }, timeout: _quick);

  test('close completes once the worker has exited', () async {
    final worker = await WorkerConnection.spawn(
      _closesOnRequest,
      '',
      debugName: 't',
    );
    final connection = _TestConnection(worker);
    await connection.close();
    expect(worker.hasExited, isTrue);
  }, timeout: _quick);
}
