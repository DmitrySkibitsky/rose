import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/features/editor/sql_completion.dart';

class FakeSchema implements CompletionSource {
  final requested = <String>[];

  @override
  List<String> get tables => const ['orders', 'order_items', 'customers'];

  @override
  List<({String name, String type})>? columnsOf(String table) {
    requested.add(table);
    return switch (table.split('.').last) {
      'orders' => const [
        (name: 'id', type: 'bigint'),
        (name: 'customer_id', type: 'bigint'),
        (name: 'total', type: 'numeric'),
      ],
      'customers' => const [
        (name: 'id', type: 'bigint'),
        (name: 'name', type: 'text'),
      ],
      _ => null,
    };
  }
}

/// Suggestions at the `|` in [sql].
List<String> at(String sql, {FakeSchema? schema}) {
  final caret = sql.indexOf('|');
  return [
    for (final s in suggest(
      statement: sql.replaceFirst('|', ''),
      caret: caret,
      source: schema ?? FakeSchema(),
      keywords: sqlKeywords,
    ))
      s.word,
  ];
}

void main() {
  test('the word at the caret and its qualifier', () {
    expect(wordAt('SELECT o.to', 11), (input: 'to', qualifier: 'o', start: 9));
    expect(wordAt('SELECT "my t".na', 16).qualifier, 'my t');
    expect(wordAt('SELECT `my t`.na', 16).qualifier, 'my t');
    expect(wordAt('SELECT x', 7), (input: '', qualifier: null, start: 7));
  });

  test('table references with and without aliases', () {
    expect(
      tableReferences(
        'SELECT * FROM orders o, public.customers AS c '
        'LEFT JOIN order_items ON true WHERE o.id = 1',
      ),
      {
        'orders': 'orders',
        'o': 'orders',
        'public.customers': 'public.customers',
        'customers': 'public.customers',
        'c': 'public.customers',
        'order_items': 'order_items',
      },
    );
    expect(tableReferences('UPDATE orders SET total = 0'), {
      'orders': 'orders',
    });
    expect(
      tableReferences("SELECT 'FROM x' FROM \"Odd Name\" t")['t'],
      'Odd Name',
    );
    expect(
      tableReferences('SELECT * FROM `shop`.`Odd Name` t')['t'],
      'shop.Odd Name',
    );
  });

  test('after FROM, JOIN and a FROM-list comma only tables', () {
    expect(at('SELECT * FROM ord|'), ['orders', 'order_items']);
    expect(at('SELECT * FROM orders o JOIN cu|'), ['customers']);
    expect(at('SELECT * FROM orders, cu|'), ['customers']);
  });

  test('alias dot offers that table\'s columns', () {
    expect(at('SELECT o.| FROM orders o'), ['id', 'customer_id', 'total']);
    expect(at('SELECT o.to| FROM orders o'), ['total']);
    expect(at('SELECT c.n| FROM orders o JOIN customers c ON true'), ['name']);
    expect(at('SELECT x.| FROM orders o'), isEmpty);
  });

  test('elsewhere columns first, then keywords and tables', () {
    expect(at('SELECT * FROM customers WHERE na| '), ['name']);
    final words = at('SELECT c| FROM customers');
    expect(words, containsAll(['CASE', 'COALESCE', 'customers']));
  });

  test('nothing for an empty word without a dot', () {
    expect(at('SELECT | FROM orders'), isEmpty);
  });

  test('a table not loaded yet asks for its columns', () {
    final schema = FakeSchema();
    expect(at('SELECT i.p| FROM order_items i', schema: schema), isEmpty);
    expect(schema.requested, ['order_items']);
  });
}
