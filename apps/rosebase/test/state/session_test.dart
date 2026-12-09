import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/state/session.dart';
import 'package:rosebase/storage/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.inMemory());
  tearDown(() => db.close());

  test("the tree's session comes back as it was saved", () {
    const TreeSession(
      expanded: {'a', 'b'},
      selected: 'b',
      topKey: 'a',
      topOffset: 3,
      pixels: 40,
    ).save(db);
    final loaded = TreeSession.load(db);
    expect(loaded.expanded, {'a', 'b'});
    expect(loaded.selected, 'b');
    expect(loaded.topKey, 'a');
    expect(loaded.topOffset, 3);
    expect(loaded.pixels, 40);
  });

  test("values of the wrong type in the tree's session are left out", () {
    db.setSetting(
      'session.tree',
      '{"expanded": [1, "a"], "selected": 5, "topKey": [], "pixels": "x"}',
    );
    final loaded = TreeSession.load(db);
    expect(loaded.expanded, {'a'});
    expect(loaded.selected, isNull);
    expect(loaded.topKey, isNull);
    expect(loaded.pixels, 0);
  });
}
