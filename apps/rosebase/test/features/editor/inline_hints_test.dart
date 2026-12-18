import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';
import 'package:rosebase/drivers/connection_profile.dart';
import 'package:rosebase/features/editor/inline_hints.dart';
import 'package:rosebase/features/editor/sql_hints.dart';

class const _Catalog({
  final Map<String, List<String>> tables = const {},
  final Map<String, List<List<String>>> routines = const {},
}) implements HintCatalog {
  @override
  List<String>? columnNames(String table) => tables[table];

  @override
  List<List<String>>? routineParameters(String routine) => routines[routine];
}

/// The hints of [sql], each with the first characters it goes before.
List<(String, String)> _hints(
  String sql, {
  DriverKind driver = .postgres,
  HintCatalog? catalog,
  int take = 1,
}) => [
  for (final h in sqlHints(sql, driver, catalog: catalog))
    (h.label, sql.substring(h.offset, h.offset + take)),
];

void main() {
  group('INSERT', () {
    test('names the column of each value of each row', () {
      expect(_hints("insert into t (id, name) values (1, 'ab'), (2, 'cd');"), [
        ('id', '1'),
        ('name', "'"),
        ('id', '2'),
        ('name', "'"),
      ]);
    });

    test('a value with commas of its own is one value', () {
      expect(
        _hints(
          "INSERT INTO t (a, b, c) VALUES (coalesce(x, y), (1 + 2), 'z')",
          take: 3,
        ),
        [('a', 'coa'), ('b', '(1 '), ('c', "'z'")],
      );
    });

    test('quoted and qualified column names are named without quotes', () {
      expect(
        _hints('insert into s.t ("Order", t.qty) values (10, 20)', take: 2),
        [('Order', '10'), ('qty', '20')],
      );
    });

    test('values past the column list have no column', () {
      expect(_hints('insert into t (a) values (1, 2)'), [('a', '1')]);
    });

    test('commas and parentheses in strings and comments are text', () {
      expect(_hints("insert into t (a, b) values ('x, (y', /* , */ 2)"), [
        ('a', "'"),
        ('b', '2'),
      ]);
    });

    test('without a column list, the table has its columns', () {
      const catalog = _Catalog(
        tables: {
          'shop.items': ['id', 'name'],
        },
      );
      expect(
        _hints("insert into shop.items values (1, 'a')", catalog: catalog),
        [('id', '1'), ('name', "'")],
      );
      expect(
        _hints('insert into other values (1)', catalog: catalog),
        isEmpty,
        reason: 'a table the catalog does not know',
      );
      expect(_hints("insert into shop.items values (1, 'a')"), isEmpty);
    });

    test('the items of a SELECT go into the columns, and those of a union', () {
      expect(
        _hints(
          'insert into t (id, name) select 1, upper(n) from u '
          'union all select 2, x.name from (values (3)) x(name)',
        ),
        [('id', '1'), ('name', 'u'), ('id', '2'), ('name', '3')],
        reason:
            "x.name says its column already; the VALUES in FROM has x's "
            'names, not the columns',
      );
    });

    test('a query in parentheses, and SQLite\'s INSERT OR REPLACE', () {
      expect(_hints('insert or replace into t (a) (select 1)'), [('a', '1')]);
    });

    test('REPLACE as a function is no statement', () {
      expect(_hints("select replace(s, 'a', 'b') from t", take: 3), [
        ('from', "'a'"),
        ('to', "'b'"),
      ]);
    });

    test('a statement after an insert is not read as its rows', () {
      expect(_hints('insert into t (a) values (1); select (2), (3)'), [
        ('a', '1'),
      ]);
    });
  });

  group('VALUES and WITH with column names', () {
    test('an aliased VALUES names its rows', () {
      expect(
        _hints("select * from (values (1, 'a'), (2, 'b')) as v(id, name)"),
        [('id', '1'), ('name', "'"), ('id', '2'), ('name', "'")],
      );
    });

    test('a WITH query that names its columns names its body', () {
      expect(
        _hints(
          'with t(id, name) as (values (1, 2)), u(n) as (select 3) '
          'select * from t',
        ),
        [('id', '1'), ('name', '2'), ('n', '3')],
      );
    });

    test('a WITH RECURSIVE query, and a MATERIALIZED one', () {
      expect(
        _hints('with recursive t(n) as materialized (select 1) select 1'),
        [('n', '1')],
      );
    });
  });

  group('rows compared', () {
    test('values of IN take the names of the row', () {
      expect(_hints("select * from t where (a, t.b) in ((1, 'x'), (2, 'y'))"), [
        ('a', '1'),
        ('b', "'"),
        ('a', '2'),
        ('b', "'"),
      ]);
    });

    test('a row compared with a row', () {
      expect(_hints('select 1 from t where x = 0 and (a, b) = (1, 2)'), [
        ('a', '1'),
        ('b', '2'),
      ]);
    });

    test('a row compared with a query', () {
      expect(_hints('delete from t where (a, b) not in (select 1, c from u)'), [
        ('a', '1'),
        ('b', 'c'),
      ]);
    });

    test('the arguments of a call are no row', () {
      expect(_hints('select 1 from t where f(a, b) = (1, 2)'), isEmpty);
    });
  });

  group('calls', () {
    test('literals passed to a built-in function take its names', () {
      expect(
        _hints(
          "select substring(name, 2, 3), date_trunc('day', created) "
          'from t',
        ),
        [('start', '2'), ('count', '3'), ('field', "'")],
      );
    });

    test('literals only, signed, cast or prefixed', () {
      expect(
        _hints(
          "select lpad(s, -1, E'x'), round(x, 2::int), round(price, digits)",
          take: 2,
        ),
        [('length', '-1'), ('fill', "E'"), ('digits', '2:')],
      );
    });

    test('the form with as many parameters as arguments, or more', () {
      expect(_hints("select generate_series(1, 10)"), [
        ('start', '1'),
        ('stop', '1'),
      ]);
      expect(_hints("select substr('abc', 2)"), [
        ('string', "'"),
        ('start', '2'),
      ]);
    });

    test("a database's routines, called or by CALL", () {
      const catalog = _Catalog(
        routines: {
          'clip': [
            ['value', 'low', 'high'],
          ],
          'app.store': [
            ['key', 'result'],
          ],
        },
      );
      expect(
        _hints(
          "select clip(x, 0, 10); call app.store('k', null)",
          catalog: catalog,
        ),
        [('low', '0'), ('high', '1'), ('key', "'"), ('result', 'n')],
      );
    });

    test("each dialect's functions", () {
      expect(_hints("select if(x > 1, 'a', 'b')", driver: .mariadb), [
        ('then', "'"),
        ('else', "'"),
      ]);
      expect(_hints("select iif(x, 1, 0)", driver: .sqlite), [
        ('then', '1'),
        ('else', '0'),
      ]);
      expect(_hints('select Nz(x, 0) from t', driver: .access), [
        ('valueifnull', '0'),
      ]);
      expect(_hints("select if(x, 'a', 'b')"), isEmpty, reason: 'PostgreSQL');
    });

    test('a name defined with parentheses is no call', () {
      expect(
        _hints(
          'create table round (a numeric(10, 2)); '
          'insert into replace (a) values (1)',
        ),
        [('a', '1')],
      );
    });
  });

  group('InlineHints', () {
    InlineHints hintsOf(String text) {
      final controller = CodeLineEditingController.fromText(text);
      addTearDown(controller.dispose);
      return InlineHints(
        .postgres,
        lines: () => controller.codeLines,
        repaint: () {},
      );
    }

    test('places the hints by line and column', () {
      final hints = hintsOf('insert into t (id, name)\nvalues (1,\n  \'a\');');
      expect(hints.at(0), isEmpty);
      expect(hints.at(1), [(column: 8, label: 'id')]);
      expect(hints.at(2), [(column: 2, label: 'name')]);
    });

    test('long lines far down a script have their hints', () {
      final row = "insert into t (a, b) values (1, '${'x' * 800}');";
      final hints = hintsOf(List.filled(1000, row).join('\n'));
      expect(hints.at(0), hasLength(2));
      expect(hints.at(600), hasLength(2));
      expect(hints.at(999), hasLength(2));
    });

    test('rows of a long INSERT far below its columns have their hints, '
        'once the text is indexed', () async {
      final rows = [
        for (var i = 0; i < 5000; i++) "  ($i, 'name $i', '${'x' * 40}')",
      ];
      final controller = CodeLineEditingController.fromText(
        'select 1;\ninsert into t (id, name, note) values\n'
        '${rows.join(',\n')};\nselect 2;',
      );
      addTearDown(controller.dispose);
      final indexed = Completer<void>();
      final hints = InlineHints(
        .postgres,
        lines: () => controller.codeLines,
        repaint: () {
          if (!indexed.isCompleted) indexed.complete();
        },
      );
      addTearDown(hints.dispose);
      expect(hints.at(2), hasLength(3), reason: 'near its columns');
      expect(hints.at(4002), isEmpty, reason: 'not indexed yet');
      await indexed.future;
      expect(hints.at(4002), [
        (column: 3, label: 'id'),
        (column: 9, label: 'name'),
        (column: 22, label: 'note'),
      ]);
      expect(hints.at(5001), hasLength(3), reason: 'the last row');
      expect(hints.at(5002), isEmpty, reason: 'the next statement');
    });

    test('a value at the start of its line has no room for a hint', () {
      final hints = hintsOf('insert into t (id) values (\n1);');
      expect(hints.at(1), isEmpty);
    });

    test('works the hints out again when asked', () {
      var columns = <String>[];
      final controller = CodeLineEditingController.fromText(
        'insert into t values (1);',
      );
      addTearDown(controller.dispose);
      var repainted = 0;
      final hints = InlineHints(
        .postgres,
        lines: () => controller.codeLines,
        catalog: _LoadingCatalog(() => columns),
        repaint: () => repainted++,
      );
      expect(hints.at(0), isEmpty);
      columns = ['id'];
      hints.refresh();
      expect(repainted, 1);
      expect(hints.at(0), [(column: 22, label: 'id')]);
    });

    testWidgets('widens the character before a value, keeping the text', (
      tester,
    ) async {
      final hints = hintsOf('insert into t (id) values (1);');
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      const line = 'insert into t (id) values (1);';
      const style = TextStyle(fontSize: 14);
      final span = hints.decorate(
        context,
        0,
        const TextSpan(text: line, style: style),
        style,
      );
      expect(span.toPlainText(), line);
      final spaced = <String>[];
      span.visitChildren((s) {
        if (s is TextSpan && (s.style?.letterSpacing ?? 0) > 0) {
          spaced.add(s.text!);
        }
        return true;
      });
      expect(spaced, ['(']);
      hints.dispose();
    });
  });
}

class const _LoadingCatalog(final List<String> Function() columns)
    implements HintCatalog {
  @override
  List<String>? columnNames(String table) => columns();

  @override
  List<List<String>>? routineParameters(String routine) => null;
}
