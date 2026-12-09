import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/schema.dart';
import 'package:rosebase/state/schema_providers.dart';

import '../support/fake_connection.dart';

/// Fails like a real connection when asked twice at once.
class _OneAtATime() extends FakeConnection {
  var busy = false;

  @override
  Future<TableDetails> describeTable(String name, {String? schema}) async {
    if (busy) throw StateError('a query is already running');
    busy = true;
    // Lets a second request start meanwhile, if the reader allowed one.
    await Future<void>.delayed(Duration.zero);
    busy = false;
    return TableDetails(name: name, columns: const [], indexes: const []);
  }
}

void main() {
  test('concurrent requests run one after another', () async {
    final reader = SchemaReader(_OneAtATime());
    final names = await Future.wait([
      for (final t in ['a', 'b', 'c']) reader.describeTable(t),
    ]);
    expect(names.map((d) => d.name), ['a', 'b', 'c']);
  });

  test('a failed request does not block the next ones', () async {
    final connection = _OneAtATime()..busy = true;
    final reader = SchemaReader(connection);
    await expectLater(reader.describeTable('a'), throwsStateError);
    connection.busy = false;
    expect((await reader.describeTable('b')).name, 'b');
  });
}
