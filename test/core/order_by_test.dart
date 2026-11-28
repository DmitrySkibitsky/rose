import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/core/order_by.dart';
import 'package:wingbase/core/sorting.dart';

void main() {
  group('parseOrderBy', () {
    test('reads each term with its direction', () {
      final terms = parseOrderBy('name, id DESC, created asc NULLS last');
      expect([for (final t in terms) t.expression], ['name', 'id', 'created']);
      expect(
        [for (final t in terms) t.direction],
        [
          SortDirection.ascending,
          SortDirection.descending,
          SortDirection.ascending,
        ],
      );
      expect(terms[2].nulls, ' NULLS LAST');
    });

    test('splits only at commas between terms', () {
      final terms = parseOrderBy(
        "coalesce(a, b) DESC, 'x,y', \"a,b\", `c,d` -- e, f\n, [g,h] /* i, j */",
      );
      expect(
        [for (final t in terms) t.expression],
        ['coalesce(a, b)', "'x,y'", '"a,b"', '`c,d`', '[g,h]'],
      );
    });

    test('an empty clause has no terms', () {
      expect(parseOrderBy(''), isEmpty);
      expect(parseOrderBy(' , -- nothing'), isEmpty);
    });
  });

  group('a term sorts on a column', () {
    bool sorts(String orderBy, String column) =>
        parseOrderBy(orderBy).single.sorts(column);

    test('named bare in any case, or quoted exactly', () {
      expect(sorts('NAME desc', 'name'), isTrue);
      expect(sorts('"Name"', 'Name'), isTrue);
      expect(sorts('"Name"', 'name'), isFalse);
      expect(sorts('`a``b`', 'a`b'), isTrue);
      expect(sorts('"a""b"', 'a"b'), isTrue);
      expect(sorts('[two words]', 'two words'), isTrue);
    });

    test('qualified with its table', () {
      expect(sorts('people.name', 'name'), isTrue);
      expect(sorts('"main" . "people"."name" DESC', 'name'), isTrue);
    });

    test('not in an expression', () {
      expect(sorts('lower(name)', 'name'), isFalse);
      expect(sorts('name || id', 'name'), isFalse);
      expect(sorts('2', 'name'), isFalse);
    });
  });

  group('sortColumn', () {
    String sort(
      String orderBy,
      SortDirection? direction, {
      bool keepOthers = false,
    }) => sortColumn(
      orderBy,
      'name',
      written: '"name"',
      direction: direction,
      keepOthers: keepOthers,
    );

    test('adds a column not sorted yet, with its direction', () {
      expect(sort('', SortDirection.ascending), '"name" ASC');
      expect(
        sort('id DESC', SortDirection.ascending, keepOthers: true),
        'id DESC, "name" ASC',
      );
    });

    test('changes the direction of a sorted column in its place', () {
      expect(
        sort(
          'id, name nulls  first, x',
          SortDirection.descending,
          keepOthers: true,
        ),
        'id, name DESC NULLS FIRST, x',
      );
    });

    test('removes a column', () {
      expect(sort('id, NAME desc', null, keepOthers: true), 'id');
      expect(sort('name DESC', null), '');
    });

    test('drops the other terms unless kept', () {
      expect(sort('id DESC, name', SortDirection.descending), 'name DESC');
      expect(sort('id DESC', SortDirection.ascending), '"name" ASC');
    });
  });

  test('columnSorts numbers the columns only when several are sorted', () {
    expect(columnSorts('b DESC', ['a', 'b']), [
      null,
      (direction: SortDirection.descending, order: null),
    ]);
    expect(columnSorts('lower(a), b', ['a', 'b']), [
      null,
      (direction: SortDirection.ascending, order: 2),
    ]);
  });

  test('a click goes from ascending to descending to not sorted', () {
    expect(SortDirection.after(null), SortDirection.ascending);
    expect(
      SortDirection.after(SortDirection.ascending),
      SortDirection.descending,
    );
    expect(SortDirection.after(SortDirection.descending), isNull);
  });
}
