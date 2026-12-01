// Generates the demo SQLite database: a small shop with realistic shapes
// (foreign keys, NULLs, JSON, blobs, a view, a 300-column table).
//
//   dart run tool/make_demo_db.dart [path]   (default: build/demo.sqlite)
//
// The data is random but deterministic, so every run produces the same file.

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

void main(List<String> args) {
  final path = args.isEmpty ? 'build/demo.sqlite' : args.first;
  final file = File(path);
  if (file.existsSync()) file.deleteSync();
  file.parent.createSync(recursive: true);

  final watch = Stopwatch()..start();
  final db = sqlite3.open(path);
  final rnd = Random(42);
  db.execute('PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON;');
  db.execute(_schema);

  void fill(String table, int rows, List<Object?> Function(int id) row) {
    final first = row(1);
    final marks = List.filled(first.length, '?').join(', ');
    final insert = db.prepare('INSERT INTO $table VALUES ($marks)');
    db.execute('BEGIN');
    for (var id = 1; id <= rows; id++) {
      insert.execute(id == 1 ? first : row(id));
    }
    db.execute('COMMIT');
    insert.close();
    stdout.writeln('  $table: $rows rows');
  }

  String pick(List<String> values) => values[rnd.nextInt(values.length)];
  String date(int fromYear, int years) {
    final start = DateTime.utc(fromYear);
    final t = start.add(Duration(seconds: rnd.nextInt(years * 365 * 86400)));
    return t.toIso8601String().substring(0, 19).replaceFirst('T', ' ');
  }

  const customers = 20000;
  const products = 2000;
  const orders = 200000;

  fill('customers', customers, (id) {
    final first = pick(_firstNames);
    final last = pick(_lastNames);
    return [
      id,
      '$first $last',
      '${first.toLowerCase()}.${last.toLowerCase()}$id@example.com',
      pick(_countries),
      date(2018, 7),
      rnd.nextInt(20) == 0 ? 1 : 0,
      rnd.nextInt(5) == 0 ? pick(_notes) : null,
    ];
  });

  fill('products', products, (id) {
    final category = pick(_categories);
    return [
      id,
      'SKU-${id.toString().padLeft(6, '0')}',
      '${pick(_adjectives)} ${pick(_nouns[category]!)}',
      category,
      (rnd.nextInt(99900) + 100) / 100,
      rnd.nextInt(500),
      '{"color": "${pick(_colors)}", "weight_g": ${rnd.nextInt(5000) + 50}, '
          '"tags": [${List.generate(rnd.nextInt(3), (_) => '"${pick(_adjectives).toLowerCase()}"').join(', ')}]}',
    ];
  });

  fill('orders', orders, (id) {
    final status = pick(_statuses);
    return [
      id,
      rnd.nextInt(customers) + 1,
      status,
      date(2021, 5),
      status == 'cancelled' ? null : (rnd.nextInt(5000000) + 500) / 100,
      '${rnd.nextInt(200) + 1} ${pick(_streets)}, ${pick(_cities)}',
    ];
  });

  var itemId = 0;
  final itemInsert = db.prepare(
    'INSERT INTO order_items VALUES (?, ?, ?, ?, ?)',
  );
  db.execute('BEGIN');
  for (var order = 1; order <= orders; order++) {
    for (var i = rnd.nextInt(5) + 1; i > 0; i--) {
      itemInsert.execute([
        ++itemId,
        order,
        rnd.nextInt(products) + 1,
        rnd.nextInt(4) + 1,
        (rnd.nextInt(99900) + 100) / 100,
      ]);
    }
  }
  db.execute('COMMIT');
  itemInsert.close();
  stdout.writeln('  order_items: $itemId rows');

  fill('events', 100000, (id) {
    final kind = pick(_eventKinds);
    return [
      id,
      date(2024, 2),
      kind,
      '{"user_id": ${rnd.nextInt(customers) + 1}, "kind": "$kind", '
          '"ip": "10.${rnd.nextInt(256)}.${rnd.nextInt(256)}.${rnd.nextInt(256)}", '
          '"duration_ms": ${rnd.nextInt(3000)}}',
      rnd.nextInt(3) == 0
          ? null
          : Uint8List.fromList(List.generate(16, (_) => rnd.nextInt(256))),
    ];
  });

  // A report-like table with 300 columns: the case the grid was built for.
  const wideColumns = 300;
  db.execute(
    'CREATE TABLE wide_report(id INTEGER PRIMARY KEY, '
    '${List.generate(wideColumns - 1, (i) => 'metric_${i + 1} ${i % 3 == 0 ? 'TEXT' : 'REAL'}').join(', ')})',
  );
  fill(
    'wide_report',
    10000,
    (id) => [
      id,
      for (var i = 1; i < wideColumns; i++)
        (i - 1) % 3 == 0
            ? pick(_statuses)
            : (rnd.nextInt(1000000) - 500000) / 100,
    ],
  );

  db.execute(_indexesAndViews);
  db.execute('PRAGMA journal_mode = DELETE; VACUUM;');
  db.close();
  final mb = (file.lengthSync() / (1024 * 1024)).toStringAsFixed(1);
  stdout.writeln('$path: $mb MB in ${watch.elapsed.inSeconds} s');
}

const _schema = '''
CREATE TABLE customers(
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  country TEXT NOT NULL,
  created_at TEXT NOT NULL,
  is_vip INTEGER NOT NULL DEFAULT 0,
  notes TEXT
);
CREATE TABLE products(
  id INTEGER PRIMARY KEY,
  sku TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL,
  category TEXT NOT NULL,
  price REAL NOT NULL,
  stock INTEGER NOT NULL,
  attributes TEXT
);
CREATE TABLE orders(
  id INTEGER PRIMARY KEY,
  customer_id INTEGER NOT NULL REFERENCES customers(id),
  status TEXT NOT NULL,
  created_at TEXT NOT NULL,
  total REAL,
  shipping_address TEXT
);
CREATE TABLE order_items(
  id INTEGER PRIMARY KEY,
  order_id INTEGER NOT NULL REFERENCES orders(id),
  product_id INTEGER NOT NULL REFERENCES products(id),
  quantity INTEGER NOT NULL,
  unit_price REAL NOT NULL
);
CREATE TABLE events(
  id INTEGER PRIMARY KEY,
  occurred_at TEXT NOT NULL,
  kind TEXT NOT NULL,
  payload TEXT,
  fingerprint BLOB
);
''';

const _indexesAndViews = '''
CREATE INDEX orders_customer ON orders(customer_id);
CREATE INDEX order_items_order ON order_items(order_id);
CREATE INDEX order_items_product ON order_items(product_id);
CREATE INDEX events_kind ON events(kind, occurred_at);
CREATE VIEW customer_revenue AS
  SELECT c.id, c.name, c.country, count(o.id) AS orders, sum(o.total) AS revenue
  FROM customers c LEFT JOIN orders o ON o.customer_id = c.id
  GROUP BY c.id;
''';

const _firstNames = [
  'Anna',
  'Boris',
  'Clara',
  'David',
  'Elena',
  'Felix',
  'Greta',
  'Hugo',
  'Irina',
  'Jonas',
  'Kira',
  'Liam',
  'Maria',
  'Nikita',
  'Olga',
  'Pavel',
  'Quinn',
  'Rosa',
  'Sergey',
  'Tanya',
  'Yuki',
  'Zoe',
];
const _lastNames = [
  'Ivanova',
  'Smith',
  'Müller',
  'Kowalski',
  'Tanaka',
  'García',
  'Novak',
  'Petrov',
  'Johnson',
  'Rossi',
  'Dubois',
  'Nielsen',
  'Popescu',
  'Kim',
];
const _countries = ['UA', 'PL', 'DE', 'US', 'JP', 'ES', 'FR', 'CZ', 'GB'];
const _notes = [
  'Prefers delivery after 18:00',
  'Asked to call before shipping',
  'Wholesale customer; invoices go to accounting@example.com',
  'Отправлять только «Новой почтой»',
  'Has a 10% loyalty discount until the end of the year',
];
const _categories = ['books', 'garden', 'kitchen', 'toys', 'electronics'];
const _nouns = {
  'books': ['Novel', 'Cookbook', 'Atlas', 'Notebook'],
  'garden': ['Shovel', 'Hose', 'Planter', 'Rake'],
  'kitchen': ['Kettle', 'Pan', 'Knife Set', 'Grinder'],
  'toys': ['Puzzle', 'Robot', 'Kite', 'Board Game'],
  'electronics': ['Headphones', 'Charger', 'Keyboard', 'Speaker'],
};
const _adjectives = ['Classic', 'Compact', 'Deluxe', 'Eco', 'Smart', 'Vintage'];
const _colors = ['black', 'white', 'green', 'red', 'blue', 'oak'];
const _statuses = ['new', 'paid', 'shipped', 'delivered', 'cancelled'];
const _streets = ['Main St', 'Oak Ave', 'Khreshchatyk', 'Rue de Rivoli'];
const _cities = ['Kyiv', 'Warsaw', 'Berlin', 'Boston', 'Osaka', 'Lyon'];
const _eventKinds = ['login', 'logout', 'view', 'add_to_cart', 'checkout'];
