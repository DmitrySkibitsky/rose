import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/core/chunk_codec.dart';
import 'package:rosebase/core/column_vector.dart';
import 'package:rosebase/core/columnar_table.dart';
import 'package:rosebase/core/table_data.dart';
import 'package:rosebase/drivers/database_connection.dart';
import 'package:rosebase/drivers/worker/worker_protocol.dart';

/// Marks the end of what a test sent, so that a test can tell that nothing
/// else was sent before it.
const _end = 'end';

/// Collects what arrives at a port until [_end].
class _Inbox() {
  final _port = ReceivePort();

  SendPort get sendPort => _port.sendPort;

  Future<List<Object?>> drain() {
    _port.sendPort.send(_end);
    return _port.takeWhile((m) => m != _end).toList();
  }
}

/// Spins until [stopwatch] shows at least [micros]: the reporter reads a
/// real clock, so the tests compare its time with clocks of their own.
void _spin(Stopwatch stopwatch, int micros) {
  while (stopwatch.elapsedMicroseconds < micros) {}
}

/// A worker: opens, echoes each command back, and on [CloseCommand] sends
/// one of each query reply, built here, and exits.
void _echoWorker(SendPort replies) {
  final commands = ReceivePort();
  replies.send(OpenedReply(commands.sendPort, handleAddress: 0x1234));
  commands.listen((command) {
    replies.send(command);
    if (command is! CloseCommand) return;
    final table = ColumnarTable(
      rowCount: 2,
      columns: const [
        ColumnSpec(name: 'id', kind: ColumnKind.integer),
        ColumnSpec(name: 'name', kind: ColumnKind.text, nullable: true),
      ],
      vectors: [
        IntVector(Int64List.fromList([1, 2])),
        (BytesVectorBuilder()
              ..add('one'.codeUnits)
              ..addEmpty())
            .buildText(NullMask(2)..setNull(1)),
      ],
    );
    replies
      ..send(
        const ColumnsReply(
          7,
          ['id', 'name'],
          [ColumnKind.integer, ColumnKind.text],
        ),
      )
      ..send(RowsReply(7, encodeChunk(table)))
      ..send(const PausedReply(7, 2))
      ..send(
        const StatementFinishedReply(7, start: 0, end: 8, elapsedMicros: 120),
      )
      ..send(
        const FailedReply(
          7,
          SqlError(
            'no such table',
            offset: 14,
            statementStart: 9,
            statementEnd: 30,
            code: 42,
          ),
        ),
      )
      ..send(
        const FinishedReply(
          7,
          rows: 2,
          affectedRows: 0,
          statements: 2,
          elapsedMicros: 300,
          cancelled: true,
        ),
      )
      ..send(const OpenFailedReply(SqlError('cannot open')));
    commands.close();
  });
}

void main() {
  group('StatementReporter', () {
    test('reports nothing before a statement starts', () async {
      final inbox = _Inbox();
      StatementReporter(inbox.sendPort).report();
      expect(await inbox.drain(), isEmpty);
    });

    test('reports a statement with its query and range', () async {
      final inbox = _Inbox();
      StatementReporter(inbox.sendPort)
        ..start(3, 10, 25)
        ..report();
      final replies = await inbox.drain();
      expect(replies, hasLength(1));
      final reply = replies.single! as StatementFinishedReply;
      expect(reply.id, 3);
      expect(reply.start, 10);
      expect(reply.end, 25);
      expect(reply.elapsedMicros, greaterThanOrEqualTo(0));
    });

    test('reports each statement once, however often asked', () async {
      final inbox = _Inbox();
      StatementReporter(inbox.sendPort)
        ..start(1, 0, 5)
        ..report()
        ..report()
        ..report();
      expect(await inbox.drain(), hasLength(1));
    });

    test('reports each statement of a script in turn', () async {
      final inbox = _Inbox();
      StatementReporter(inbox.sendPort)
        ..start(1, 0, 9)
        ..report()
        ..start(1, 10, 18)
        ..report()
        ..report()
        ..start(1, 19, 30)
        ..report();
      final replies = (await inbox.drain()).cast<StatementFinishedReply>();
      expect(
        [for (final r in replies) (r.start, r.end)],
        [(0, 9), (10, 18), (19, 30)],
      );
    });

    test('a statement started but never reported sends nothing', () async {
      final inbox = _Inbox();
      StatementReporter(inbox.sendPort).start(1, 0, 9);
      expect(await inbox.drain(), isEmpty);
    });

    test('times a statement from its start to the first report', () async {
      final inbox = _Inbox();
      final reporter = StatementReporter(inbox.sendPort);
      final outer = Stopwatch()..start();
      reporter.start(1, 0, 9);
      final inner = Stopwatch()..start();
      _spin(inner, 2000);
      inner.stop();
      reporter.report();
      outer.stop();
      // More time passes before a repeated report, which must not count.
      final later = Stopwatch()..start();
      _spin(later, 2000);
      reporter.report();

      final reply = (await inbox.drain()).single! as StatementFinishedReply;
      expect(
        reply.elapsedMicros,
        inInclusiveRange(inner.elapsedMicroseconds, outer.elapsedMicroseconds),
      );
    });

    test('times each statement from its own start', () async {
      final inbox = _Inbox();
      final reporter = StatementReporter(inbox.sendPort)..start(1, 0, 9);
      final first = Stopwatch()..start();
      _spin(first, 5000);
      reporter.report();
      final second = Stopwatch()..start();
      reporter.start(1, 10, 18);
      reporter.report();
      second.stop();

      final replies = (await inbox.drain()).cast<StatementFinishedReply>();
      expect(replies, hasLength(2));
      expect(
        replies.last.elapsedMicros,
        lessThanOrEqualTo(second.elapsedMicroseconds),
      );
    });
  });

  group('FailedReply.unexpected', () {
    test('passes an SqlError through unchanged', () {
      const error = SqlError(
        'syntax error',
        offset: 3,
        statementStart: 0,
        statementEnd: 10,
        code: 1,
      );
      final reply = FailedReply.unexpected(5, error, StackTrace.empty);
      expect(reply.id, 5);
      expect(reply.error, same(error));
    });

    test('turns any other error into an SqlError with its text', () {
      final reply = FailedReply.unexpected(
        6,
        StateError('connection lost'),
        StackTrace.current,
      );
      expect(reply.id, 6);
      expect(reply.error.message, 'Bad state: connection lost');
      expect(reply.error.offset, isNull);
      expect(reply.error.statementStart, isNull);
      expect(reply.error.code, isNull);
    });

    test('turns a thrown non-error value into its text', () {
      final reply = FailedReply.unexpected(1, 42, StackTrace.empty);
      expect(reply.error.message, '42');
    });
  });

  test('commands and replies keep their content across isolates', () async {
    final replies = ReceivePort();
    final received = StreamIterator(replies);
    final exited = ReceivePort();
    await Isolate.spawn(
      _echoWorker,
      replies.sendPort,
      onExit: exited.sendPort,
      debugName: 'echo',
    );
    Future<Object?> next() async {
      expect(await received.moveNext(), isTrue);
      return received.current;
    }

    final opened = await next() as OpenedReply;
    expect(opened.handleAddress, 0x1234);
    opened.commands
      ..send(const ExecuteCommand(7, 'select 1; select 2', 500))
      ..send(const FetchMoreCommand(7, 1000))
      ..send(const FetchMoreCommand(7, null))
      ..send(const CancelCommand(7))
      ..send(const CloseCommand());

    final execute = await next() as ExecuteCommand;
    expect(
      (execute.id, execute.sql, execute.fetchLimit),
      (7, 'select 1; select 2', 500),
    );
    final more = await next() as FetchMoreCommand;
    expect((more.id, more.limit), (7, 1000));
    final rest = await next() as FetchMoreCommand;
    expect((rest.id, rest.limit), (7, null));
    expect((await next() as CancelCommand).id, 7);
    expect(await next(), isA<CloseCommand>());

    final columns = await next() as ColumnsReply;
    expect(columns.id, 7);
    expect(columns.names, ['id', 'name']);
    expect(columns.kinds, [ColumnKind.integer, ColumnKind.text]);
    final rows = await next() as RowsReply;
    final table = decodeChunk(rows.chunk);
    expect(rows.id, 7);
    expect(table.rowCount, 2);
    expect(table.columns.map((c) => c.name), ['id', 'name']);
    expect(table.columns.map((c) => c.nullable), [false, true]);
    expect(table.format(0, 0), '1');
    expect(table.format(1, 0), '2');
    expect(table.format(0, 1), 'one');
    expect(table.isNull(1, 1), isTrue);
    final paused = await next() as PausedReply;
    expect((paused.id, paused.rows), (7, 2));
    final statement = await next() as StatementFinishedReply;
    expect(
      (statement.id, statement.start, statement.end, statement.elapsedMicros),
      (7, 0, 8, 120),
    );
    final failed = await next() as FailedReply;
    expect(failed.id, 7);
    expect(
      (
        failed.error.message,
        failed.error.offset,
        failed.error.statementStart,
        failed.error.statementEnd,
        failed.error.code,
      ),
      ('no such table', 14, 9, 30, 42),
    );
    final finished = await next() as FinishedReply;
    expect(
      (
        finished.id,
        finished.rows,
        finished.affectedRows,
        finished.statements,
        finished.elapsedMicros,
        finished.cancelled,
      ),
      (7, 2, 0, 2, 300, true),
    );
    expect((await next() as OpenFailedReply).error.message, 'cannot open');

    await exited.first;
    replies.close();
    exited.close();
  }, timeout: const Timeout(Duration(seconds: 10)));
}
