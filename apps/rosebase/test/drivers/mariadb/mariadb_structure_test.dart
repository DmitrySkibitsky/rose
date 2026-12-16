import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/mariadb/mariadb_connection.dart';
import 'package:rosebase/drivers/structure/mariadb_structure.dart';
import 'package:rosebase/drivers/structure/table_structure.dart';

/// Server for these tests, e.g. from `make mariadb-start`; they are
/// skipped without it. The user must be allowed to create databases.
final _url = Platform.environment['ROSEBASE_MARIADB'];

MariaDbTarget _target({String? database}) {
  final uri = Uri.parse(_url!);
  final user = uri.userInfo.split(':');
  return MariaDbTarget(
    host: uri.host,
    port: uri.port,
    database: database ?? uri.pathSegments.first,
    user: user.first,
    password: user.length > 1 ? user[1] : null,
  );
}

void main() {
  const dialect = MariaDbStructure();
  late String db;
  late MariaDbConnection c;

  Future<void> run(String sql) => c.execute(sql).drain<void>();

  setUp(() async {
    if (_url == null) return;
    db = 'wb_structure_${Random().nextInt(1 << 30)}';
    final admin = await MariaDbConnection.open(_target());
    await admin.execute('CREATE DATABASE $db').drain<void>();
    await admin.close();
    c = await MariaDbConnection.open(_target(database: db));
    await run('''
      CREATE TABLE customers (id int PRIMARY KEY) ENGINE = InnoDB;
      CREATE TABLE orders (
        id int unsigned NOT NULL AUTO_INCREMENT,
        customer int NOT NULL,
        code varchar(20) COLLATE utf8mb4_bin,
        total decimal(10, 2) DEFAULT 0 COMMENT 'Sum',
        doubled decimal(12, 2) AS (total * 2) VIRTUAL,
        touched timestamp NULL DEFAULT NULL ON UPDATE current_timestamp(),
        secret int INVISIBLE,
        PRIMARY KEY (id),
        UNIQUE KEY orders_code (code),
        KEY orders_total (total),
        CONSTRAINT orders_customer FOREIGN KEY (customer)
          REFERENCES customers (id) ON DELETE CASCADE,
        CONSTRAINT positive CHECK (total >= 0)
      ) ENGINE = InnoDB COMMENT = 'Orders' AUTO_INCREMENT = 10
        DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_general_ci;
      CREATE TRIGGER orders_touch BEFORE INSERT ON orders
        FOR EACH ROW SET NEW.total = NEW.total;
      INSERT INTO customers VALUES (1);
      INSERT INTO orders (customer, code, total) VALUES (1, 'a', 5);
    ''');
  });

  tearDown(() async {
    if (_url == null) return;
    await run('DROP DATABASE $db');
    await c.close();
  });

  Future<TableStructure> read([String table = 'orders']) async =>
      (await c.tableStructure(table)).numbered();

  Future<void> apply(TableStructure from, TableStructure to) =>
      run(dialect.script(dialect.alter(from, to)));

  test('finds the keys that point at a table', () async {
    await run('''
      CREATE TABLE returns (
        id int PRIMARY KEY,
        customer int,
        CONSTRAINT returns_customer FOREIGN KEY (customer)
          REFERENCES customers (id) ON UPDATE CASCADE
      ) ENGINE = InnoDB;
    ''');
    final references = await c.referencesTo('customers');
    expect(
      references.map(
        (r) =>
            '${r.schema}.${r.table}.${r.key.name}'
            '(${r.key.columns.join(', ')}) → ${r.key.targetColumns.join(', ')}',
      ),
      [
        'null.orders.orders_customer(customer) → id',
        'null.returns.returns_customer(customer) → id',
      ],
    );
    expect(references.first.key.onDelete, ReferenceAction.cascade);
    expect(references.last.key.onUpdate, ReferenceAction.cascade);
    expect(await c.referencesTo('orders'), isEmpty);
  }, skip: _url == null);

  test('reads every kind of item', () async {
    final t = await read();
    expect(t.engine, 'InnoDB');
    expect(t.comment, 'Orders');
    expect(t.collation, 'utf8mb4_general_ci');
    expect(t.autoIncrement, greaterThanOrEqualTo(10));
    final [id, customer, code, total, doubled, touched, secret] = t.columns;
    expect(id.type, 'int(10) unsigned');
    expect(id.autoIncrement, isTrue);
    expect(customer.notNull, isTrue);
    expect(code.collation, 'utf8mb4_bin');
    expect(total.expression, '0.00');
    expect(total.comment, 'Sum');
    expect(doubled.generation, ColumnGeneration.virtual);
    expect(doubled.expression, contains('total'));
    expect(touched.onUpdate, 'current_timestamp()');
    expect(touched.expression, isNull);
    expect(secret.hidden, isTrue);
    expect(t.keys.map((k) => '${k.name} ${k.primary} ${k.columns}'), [
      'PRIMARY true [id]',
      'orders_code false [code]',
    ]);
    expect(t.indexes.map((i) => i.name), contains('orders_total'));
    final fk = t.foreignKeys.single;
    expect(fk.targetTable, 'customers');
    expect(fk.targetSchema, isNull);
    expect(fk.onDelete, ReferenceAction.cascade);
    expect(t.checks.single.name, 'positive');
    expect(t.triggers.single.body, 'SET NEW.total = NEW.total');
  }, skip: _url == null);

  test('changes, moves and adds columns and items, and reads back what it '
      'wrote', () async {
    final from = await read();
    final [id, customer, code, total, doubled, touched, secret] = from.columns;
    final to = from.copyWith(
      name: 'purchases',
      comment: 'Purchases',
      columns: [
        id,
        total.copyWith(notNull: true, comment: ''),
        customer,
        code.renamed('ref').copyWith(type: 'varchar(40)'),
        const ColumnDef(name: 'note', type: 'text', comment: 'Free text'),
        doubled,
        touched,
        secret.copyWith(hidden: false),
      ],
      keys: [from.keys.first],
      indexes: [
        for (final i in from.indexes)
          if (i.name == 'orders_total')
            i.copyWith(columns: ['total', 'ref'])
          else
            i,
      ],
      checks: [from.checks.single.copyWith(expression: 'total > 0')],
      triggers: [
        from.triggers.single.copyWith(
          body: 'BEGIN\n  SET NEW.total = NEW.total + 1;\nEND',
        ),
      ],
    );
    final script = dialect.script(dialect.alter(from, to));
    expect(script, contains('DELIMITER \$\$'));
    await apply(from, to);
    final after = await read('purchases');
    expect(after.comment, 'Purchases');
    expect(after.columns.map((c) => c.name), [
      'id',
      'total',
      'customer',
      'ref',
      'note',
      'doubled',
      'touched',
      'secret',
    ]);
    expect(after.columns[1].notNull, isTrue);
    expect(after.columns[3].type, 'varchar(40)');
    expect(after.columns[4].comment, 'Free text');
    expect(after.columns[7].hidden, isFalse);
    expect(after.keys.single.primary, isTrue);
    expect(after.indexes.firstWhere((i) => i.name == 'orders_total').columns, [
      'total',
      'ref',
    ]);
    expect(after.checks.single.expression, contains('> 0'));
    expect(after.triggers.single.body, contains('NEW.total + 1'));
  }, skip: _url == null);
}
