import 'dart:async';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'chunk_codec.dart';
import 'column_vector.dart';
import 'columnar_table.dart';
import 'table_data.dart';

/// Generates a synthetic table on a background isolate so the UI stays
/// responsive while tens of millions of cells are produced.
///
/// The result is returned through `Isolate.exit`, which hands the objects
/// over without copying them.
Future<ColumnarTable> generateSyntheticTable({
  required int rows,
  required int columns,
  int seed = 42,
}) {
  return Isolate.run(
    () => buildSyntheticTable(rows: rows, columns: columns, seed: seed),
    debugName: 'synthetic-table',
  );
}

/// Streams a synthetic table in chunks of [chunkRows] rows, generated on a
/// background isolate, like a query result arriving from a server.
///
/// Every chunk has the same columns; `id` continues across chunks.
/// Cancelling the subscription stops the isolate.
Stream<ColumnarTable> streamSyntheticTable({
  required int rows,
  required int columns,
  int chunkRows = 10000,
  int seed = 42,
}) {
  late final StreamController<ColumnarTable> controller;
  ReceivePort? port;
  Isolate? isolate;
  var cancelled = false;

  controller = StreamController(
    onListen: () async {
      final receive = port = ReceivePort();
      receive.listen((message) {
        if (message is EncodedChunk) {
          controller.add(decodeChunk(message));
        } else {
          receive.close();
          unawaited(controller.close());
        }
      });
      final spawned = await Isolate.spawn(_streamChunks, (
        receive.sendPort,
        rows,
        columns,
        chunkRows,
        seed,
      ), debugName: 'synthetic-stream');
      if (cancelled) {
        spawned.kill(priority: Isolate.immediate);
      } else {
        isolate = spawned;
      }
    },
    onCancel: () {
      cancelled = true;
      isolate?.kill(priority: Isolate.immediate);
      port?.close();
    },
  );
  return controller.stream;
}

void _streamChunks((SendPort, int, int, int, int) request) {
  final (port, rows, columns, chunkRows, seed) = request;
  for (var start = 0; start < rows; start += chunkRows) {
    final chunk = buildSyntheticTable(
      rows: min(chunkRows, rows - start),
      columns: columns,
      seed: seed + start,
      firstRowId: start + 1,
    );
    port.send(encodeChunk(chunk));
  }
  port.send(null);
}

/// Synchronous generator; use [generateSyntheticTable] from UI code.
///
/// Column 0 is always a non-null `id` starting at [firstRowId]; the rest
/// cycle through all [ColumnKind]s, every third column is nullable (~10%
/// nulls).
ColumnarTable buildSyntheticTable({
  required int rows,
  required int columns,
  int seed = 42,
  int firstRowId = 1,
}) {
  assert(rows >= 0 && columns >= 1);
  final rnd = Random(seed);
  final dictionary = _buildDictionary(rnd, 4096);

  final specs = <ColumnSpec>[
    const ColumnSpec(name: 'id', kind: ColumnKind.integer),
  ];
  final ids = Int64List(rows);
  for (var i = 0; i < rows; i++) {
    ids[i] = firstRowId + i;
  }
  final vectors = <ColumnVector>[IntVector(ids)];

  for (var c = 1; c < columns; c++) {
    final kind = _kindCycle[(c - 1) % _kindCycle.length];
    final nullable = c % 3 == 0;
    specs.add(
      ColumnSpec(
        name: '${_namePrefix(kind, c)}_$c',
        kind: kind,
        nullable: nullable,
      ),
    );
    final nulls = nullable ? _randomNulls(rnd, rows) : null;
    vectors.add(_randomVector(rnd, kind, rows, dictionary, nulls));
  }

  return ColumnarTable(
    rowCount: rows,
    columns: specs,
    vectors: vectors,
    sharedBytes: dictionary.fold(0, (sum, s) => sum + s.length * 2),
  );
}

const _kindCycle = [
  ColumnKind.integer,
  ColumnKind.text,
  ColumnKind.decimal,
  ColumnKind.timestamp,
  ColumnKind.text,
  ColumnKind.boolean,
  ColumnKind.integer,
  ColumnKind.text,
  ColumnKind.real,
  ColumnKind.blob,
];

String _namePrefix(ColumnKind kind, int index) {
  final names = switch (kind) {
    ColumnKind.integer => const ['quantity', 'user_id', 'version', 'rank'],
    ColumnKind.decimal => const ['amount', 'price', 'balance', 'ratio'],
    ColumnKind.real => const ['weight', 'latitude', 'temperature'],
    ColumnKind.text => const ['title', 'email', 'comment', 'status', 'code'],
    ColumnKind.boolean => const ['is_active', 'verified', 'archived'],
    ColumnKind.timestamp => const ['created_at', 'updated_at', 'paid_at'],
    ColumnKind.blob => const ['avatar', 'payload'],
  };
  return names[index % names.length];
}

NullMask _randomNulls(Random rnd, int rows) {
  final mask = NullMask(rows);
  for (var i = 0; i < rows; i++) {
    if (rnd.nextInt(10) == 0) mask.setNull(i);
  }
  return mask;
}

ColumnVector _randomVector(
  Random rnd,
  ColumnKind kind,
  int rows,
  List<String> dictionary,
  NullMask? nulls,
) {
  switch (kind) {
    case ColumnKind.integer:
      final values = Int64List(rows);
      final magnitude = 1 << (4 + rnd.nextInt(26));
      for (var i = 0; i < rows; i++) {
        values[i] = rnd.nextInt(magnitude);
      }
      return IntVector(values, nulls);
    case ColumnKind.decimal:
      final values = Float64List(rows);
      for (var i = 0; i < rows; i++) {
        values[i] = rnd.nextDouble() * 100000;
      }
      return DecimalVector(values, nulls: nulls);
    case ColumnKind.real:
      final values = Float64List(rows);
      for (var i = 0; i < rows; i++) {
        values[i] = rnd.nextDouble() * 1000 - 500;
      }
      return RealVector(values, nulls);
    case ColumnKind.blob:
      final builder = BytesVectorBuilder();
      for (var i = 0; i < rows; i++) {
        builder.add(
          Uint8List.fromList(List.generate(8, (_) => rnd.nextInt(256))),
        );
      }
      return builder.buildBlob(nulls);
    case ColumnKind.text:
      final codes = Uint16List(rows);
      for (var i = 0; i < rows; i++) {
        codes[i] = rnd.nextInt(dictionary.length);
      }
      return DictionaryTextVector(codes, dictionary, nulls);
    case ColumnKind.boolean:
      final values = Uint8List(rows);
      for (var i = 0; i < rows; i++) {
        values[i] = rnd.nextBool() ? 1 : 0;
      }
      return BoolVector(values, nulls);
    case ColumnKind.timestamp:
      // 2020-01-01 plus up to ~6 years.
      const base = 1577836800 * 1000000;
      const span = 6 * 365 * 86400;
      final values = Int64List(rows);
      for (var i = 0; i < rows; i++) {
        values[i] = base + rnd.nextInt(span) * 1000000;
      }
      return TimestampVector(values, nulls);
  }
}

/// Mix of short words, long sentences (to exercise ellipsis), e-mails,
/// hex codes, JSON documents and non-Latin text.
List<String> _buildDictionary(Random rnd, int size) {
  const words = [
    'alpha',
    'bravo',
    'charlie',
    'delta',
    'echo',
    'foxtrot',
    'golf',
    'hotel',
    'india',
    'juliet',
    'kilo',
    'lima',
    'mike',
    'november',
    'oscar',
    'papa',
    'quebec',
    'romeo',
    'sierra',
    'tango',
    'uniform',
    'victor',
    'whiskey',
    'xray',
    'yankee',
    'zulu',
    'order',
    'invoice',
    'pending',
    'shipped',
    'refund',
    'customer',
    'warehouse',
    'привет',
    'заказ',
    'доставка',
    'склад',
    'データ',
    'テーブル',
  ];
  String word() => words[rnd.nextInt(words.length)];

  String json() {
    final tags = List.generate(rnd.nextInt(4), (_) => '"${word()}"').join(', ');
    return '{"id": ${rnd.nextInt(100000)}, "status": "${word()}", '
        '"tags": [$tags], "meta": {"score": ${rnd.nextInt(1000) / 10}, '
        '"active": ${rnd.nextBool()}}}';
  }

  return List<String>.generate(size, (i) {
    if (i % 10 == 9) return json();
    switch (i % 5) {
      case 0:
        return word();
      case 1:
        return '${word()}.${word()}@example.com';
      case 2:
        return List.generate(
          4,
          (_) => rnd.nextInt(1 << 16),
        ).map((v) => v.toRadixString(16).padLeft(4, '0')).join('-');
      default:
        return List.generate(2 + rnd.nextInt(14), (_) => word()).join(' ');
    }
  }, growable: false);
}
