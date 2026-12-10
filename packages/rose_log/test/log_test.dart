import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:rose_log/rose_log.dart';

enum _Driver() {
  postgres,
}

final class _LeakyException() implements Exception {
  @override
  String toString() =>
      "password=hunter2 host=db.internal.example SELECT * FROM users WHERE name = 'Ann'";
}

void _logFromIsolate(SendPort port) {
  Log.forwardTo(port);
  Log.info('from a worker', {'rows': LogValue.number(3)});
}

void main() {
  late Directory dir;
  late LogFile file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('rose_log_test');
    file = LogFile.open(dir, 'app');
    Log.sink = file.write;
    Log.clock = () => DateTime.utc(2026, 12, 10, 14, 3, 12, 123);
  });

  tearDown(() {
    Log.sink = null;
    Log.clock = DateTime.now;
    file.close();
    dir.deleteSync(recursive: true);
  });

  test('a record is one line with its fields, then its stack', () {
    Log.error(
      'query failed unexpectedly',
      RangeError(5),
      StackTrace.fromString('#0 main (file.dart:1)\n#1 run (file.dart:2)\n'),
      fields: {
        'rows': LogValue.number(12),
        'driver': LogValue.name(_Driver.postgres),
        'took': LogValue.duration(const Duration(milliseconds: 412)),
        'cancelled': LogValue.flag(false),
      },
    );
    expect(
      file.current.readAsStringSync(),
      '2026-12-10T14:03:12.123Z ERROR   query failed unexpectedly rows=12 '
      'driver=postgres took=412ms cancelled=false error=RangeError\n'
      '    #0 main (file.dart:1)\n'
      '    #1 run (file.dart:2)\n',
    );
  });

  test('an error is written by its type, never by its text', () {
    Log.error('connection failed', _LeakyException(), StackTrace.current);
    Log.warning('connection failed', error: _LeakyException());
    final text = file.current.readAsStringSync();
    expect(text, contains('error=_LeakyException'));
    for (final secret in ['hunter2', 'db.internal', 'SELECT', 'Ann']) {
      expect(text, isNot(contains(secret)));
    }
  });

  test('without a sink records are dropped', () {
    Log.sink = null;
    Log.info('nobody listens');
    expect(file.current.readAsStringSync(), isEmpty);
  });

  test('a full file moves aside and the oldest is deleted', () {
    file.close();
    file = LogFile.open(dir, 'app', maxBytes: 200, keep: 2);
    Log.sink = file.write;
    for (var i = 0; i < 20; i++) {
      Log.info('a line long enough to fill the file', {
        'i': LogValue.number(i),
      });
    }
    expect(file.files.map((f) => f.uri.pathSegments.last), [
      'app.log',
      'app.1.log',
      'app.2.log',
    ]);
    expect(dir.listSync(), hasLength(3));
    for (final f in file.files) {
      // A file passes the limit by at most the record that filled it.
      expect(f.lengthSync(), lessThan(300));
    }
    final kept = [for (final f in file.files) f.readAsStringSync()].join();
    expect(kept, contains(' i=19\n'));
    expect(kept, isNot(contains(' i=0\n')));
  });

  test('records of another isolate reach this one', () async {
    final received = Completer<LogRecord>();
    Log.sink = received.complete;
    await Isolate.spawn(_logFromIsolate, Log.listenToIsolates());
    final record = await received.future;
    expect(record.message, 'from a worker');
    expect(record.fields['rows']?.text, '3');
  });
}
