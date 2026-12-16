// The saved queries: Access keeps no SQL text, only the parts of each query
// as rows of MSysQueries, from which the text is rebuilt as Jackcess does
// (docs/architecture/008-access.md#saved-queries).

import 'jet_database.dart';
import 'jet_file.dart';

/// What a saved query does, by the Flag of its type row.
enum JetQueryType(
  final int code, {
  final bool selects = false,

  /// The statement an action query is, as SQL writes it: the routine's
  /// detail in the tree.
  final String statement = 'SELECT',
}) {
  select(1, selects: true),
  makeTable(2, statement: 'SELECT INTO'),
  append(3, statement: 'INSERT'),
  update(4, statement: 'UPDATE'),
  delete(5, statement: 'DELETE'),
  crossTab(6, selects: true, statement: 'TRANSFORM'),
  dataDefinition(7, statement: 'DDL'),
  passThrough(8, statement: 'PASS-THROUGH'),
  union(9, selects: true, statement: 'UNION');

  static JetQueryType? fromCode(int code) {
    for (final t in values) {
      if (t.code == code) return t;
    }
    return null;
  }
}

/// A saved query and its Access SQL.
final class const JetQuery(
  final String name,
  final JetQueryType type,
  final String sql,
);

/// The saved queries of [db] that are not the system's, sorted by name.
/// One whose rows make no sense is left out.
List<JetQuery> readQueries(JetDatabase db) {
  final queries = [
    for (final o in db.objects)
      if (o.type == .query && !o.system && !o.name.startsWith('~')) o,
  ];
  if (queries.isEmpty) return const [];
  final table = db.table('MSysQueries');
  if (table == null) return const [];
  int column(String name) {
    final i = table.columns.indexWhere((c) => c.name == name);
    if (i < 0) throw JetFormatException('MSysQueries has no $name column');
    return i;
  }

  final (objectId, attribute, expression, flag, name1, name2) = (
    column('ObjectId'),
    column('Attribute'),
    column('Expression'),
    column('Flag'),
    column('Name1'),
    column('Name2'),
  );
  final rows = <int, List<_Row>>{};
  for (final row in table.rows(db.file)) {
    final id = row[objectId];
    if (id is! int) continue;
    rows
        .putIfAbsent(id & 0x00FFFFFF, () => [])
        .add(
          _Row(
            row[attribute] as int? ?? -1,
            expression: row[expression] as String?,
            flag: row[flag] as int?,
            name1: row[name1] as String?,
            name2: row[name2] as String?,
          ),
        );
  }
  final result = <JetQuery>[];
  for (final o in queries) {
    final parts = _Parts(rows[o.id] ?? const []);
    final type = JetQueryType.fromCode(parts.one(_Attribute.type)?.flag ?? 0);
    if (type == null) continue;
    final String sql;
    try {
      sql = parts.sql(type);
    } on JetFormatException {
      continue;
    }
    result.add(JetQuery(o.name, type, sql));
  }
  return result
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
}

/// What a row of MSysQueries describes, by its Attribute.
enum _Attribute(final int code) {
  type(1),
  parameter(2),
  flag(3),
  remoteDatabase(4),
  table(5),
  column(6),
  join(7),
  where(8),
  groupBy(9),
  having(10),
  orderBy(11),
}

final class const _Row(
  final int attribute, {
  final String? expression,
  final int? flag,
  final String? name1,
  final String? name2,
});

// Flags of the flag row.
const _selectStar = 0x01;
const _distinct = 0x02;
const _ownerAccess = 0x04;
const _distinctRow = 0x08;
const _top = 0x10;
const _percent = 0x20;

// Flags of a crosstab's column rows.
const _pivot = 0x01;
const _normal = 0x02;

/// An append query's column row with a value instead of a select column.
const _appendValue = 0x8000;

/// A union without ALL.
const _unionDistinct = 0x02;

class _Parts(final List<_Row> rows) {
  List<_Row> all(_Attribute a) => [
    for (final r in rows)
      if (r.attribute == a.code) r,
  ];

  _Row? one(_Attribute a) {
    final found = all(a);
    if (found.length > 1) {
      throw JetFormatException('A query has ${found.length} ${a.name} rows');
    }
    return found.firstOrNull;
  }

  bool hasFlag(int mask) => ((one(.flag)?.flag ?? 0) & mask) != 0;

  String sql(JetQueryType type) {
    final out = StringBuffer();
    switch (type) {
      case .dataDefinition || .passThrough:
        // Stored with a closing NUL.
        return (one(.type)?.expression ?? '').replaceAll('\x00', '');
      case .select:
        out.write(_select(all(.column), all(.groupBy)));
      case .makeTable:
        out.write(
          _select(
            all(.column),
            all(.groupBy),
            into: _qualified(one(.type)?.name1 ?? ''),
          ),
        );
      case .crossTab:
        final columns = all(.column);
        final transform = columns
            .where((c) => (c.flag ?? 0) & (_pivot | _normal) == 0)
            .singleOrNull;
        if (transform?.expression case final e?) {
          out.write('TRANSFORM $e${_alias(transform!.name1)}\n');
        }
        out.write(
          _select(
            [
              for (final c in columns)
                if ((c.flag ?? 0) & _normal != 0) c,
            ],
            [
              for (final g in all(.groupBy))
                if ((g.flag ?? 0) & _normal != 0) g,
            ],
          ),
        );
        final pivot = columns.where((c) => (c.flag ?? 0) & _pivot != 0);
        out.write('\nPIVOT ${pivot.singleOrNull?.expression ?? ''}');
      case .append:
        out.write('INSERT INTO ${_qualified(one(.type)?.name1 ?? '')}');
        final columns = all(.column);
        final targets = [
          for (final c in columns)
            if (c.name2 case final n?) _qualified(n),
        ];
        if (targets.isNotEmpty) out.write(' (${targets.join(', ')})');
        out.write('\n');
        final values = [
          for (final c in columns)
            if ((c.flag ?? 0) & _appendValue != 0) c.expression ?? '',
        ];
        if (values.isNotEmpty) {
          out.write('VALUES (${values.join(', ')})');
        } else {
          out.write(
            _select([
              for (final c in columns)
                if ((c.flag ?? 0) & _appendValue == 0) c,
            ], all(.groupBy)),
          );
        }
      case .update:
        out.write('UPDATE ${_from().join(', ')}\nSET ');
        out.write(
          [
            for (final c in all(.column))
              '${_qualified(c.name2 ?? '')} = ${c.expression ?? ''}',
          ].join(', '),
        );
        if (one(.where)?.expression case final w?) out.write('\nWHERE $w');
      case .delete:
        out.write('DELETE ');
        out.write(_select(all(.column), all(.groupBy), prefix: false));
      case .union:
        String part(String id) {
          final row = all(.table).where((t) => t.name2 == id).firstOrNull;
          if (row == null) {
            throw const JetFormatException('A union query lacks a part');
          }
          return row.expression!.trim().replaceAll(RegExp(r'[\r\n]+'), '\n');
        }
        out.write(part('X7YZ_____1'));
        out.write('\nUNION ${hasFlag(_unionDistinct) ? '' : 'ALL '}');
        out.write(part('X7YZ_____2'));
        _orderBy(out);
    }
    final parameters = [
      for (final p in all(.parameter))
        '${p.name1} ${_parameterTypes[p.flag] ?? 'Value'}',
    ];
    final owner = hasFlag(_ownerAccess) ? '\nWITH OWNERACCESS OPTION' : '';
    return '${parameters.isEmpty ? '' : 'PARAMETERS ${parameters.join(', ')};\n'}'
        '$out$owner;';
  }

  String _select(
    List<_Row> columns,
    List<_Row> groups, {
    String? into,
    bool prefix = true,
  }) {
    final out = StringBuffer();
    if (prefix) {
      out.write('SELECT ');
      if (hasFlag(_distinct)) {
        out.write('DISTINCT ');
      } else if (hasFlag(_distinctRow)) {
        out.write('DISTINCTROW ');
      } else if (hasFlag(_top)) {
        out.write('TOP ${one(.flag)?.name1}');
        out.write(hasFlag(_percent) ? ' PERCENT ' : ' ');
      }
    }
    out.write(
      [
        for (final c in columns) '${c.expression ?? ''}${_alias(c.name1)}',
        if (hasFlag(_selectStar)) '*',
      ].join(', '),
    );
    if (into != null) out.write(' INTO $into');
    final from = _from();
    if (from.isNotEmpty) {
      out.write('\nFROM ${from.join(', ')}');
      if (one(.remoteDatabase) case final remote?) {
        out.write(" IN '${remote.name1 ?? ''}'");
        if (remote.expression case final type?) out.write(' [$type]');
      }
    }
    if (one(.where)?.expression case final w?) out.write('\nWHERE $w');
    if (groups.isNotEmpty) {
      out.write('\nGROUP BY ${groups.map((g) => g.expression).join(', ')}');
    }
    if (one(.having)?.expression case final h?) out.write('\nHAVING $h');
    _orderBy(out);
    return out.toString();
  }

  void _orderBy(StringBuffer out) {
    final orders = all(.orderBy);
    if (orders.isEmpty) return;
    out.write('\nORDER BY ');
    out.write(
      [
        for (final o in orders)
          '${o.expression}${o.name1?.toUpperCase() == 'D' ? ' DESC' : ''}',
      ].join(', '),
    );
  }

  /// The tables, joined as the join rows say.
  List<String> _from() {
    final sources = <_Source>[
      for (final t in all(.table))
        _Table(
          t.name2 ?? t.name1 ?? '',
          '${t.expression == null ? '' : '${_bracketed(t.expression!)}.'}'
          '${t.name1 == null ? '' : _qualified(t.name1!)}'
          '${_alias(t.name2)}',
        ),
    ];
    for (final join in all(.join)) {
      final (fromName, toName) = (join.name1 ?? '', join.name2 ?? '');
      _Source? from, to;
      for (var i = 0; i < sources.length && (from == null || to == null);) {
        final s = sources[i];
        if (from == null && s.contains(fromName)) {
          from = s;
          if (to == null && s.contains(toName)) {
            to = s;
            break;
          }
          sources.removeAt(i);
        } else if (to == null && s.contains(toName)) {
          to = s;
          sources.removeAt(i);
        } else {
          i++;
        }
      }
      from ??= _Table(fromName, _qualified(fromName));
      to ??= _Table(toName, _qualified(toName));
      if (identical(from, to)) {
        if (from case _Join(:final type, :final on) when type == join.flag) {
          // Conditions of one join come in reverse order.
          on.insert(0, join.expression ?? '');
          continue;
        }
        throw const JetFormatException('A query joins a table twice');
      }
      final type = _joinTypes[join.flag];
      if (type == null) {
        throw JetFormatException('Unknown join type ${join.flag}');
      }
      sources.add(_Join(from, to, join.flag, type, [join.expression ?? '']));
    }
    return [for (final s in sources) s.sql(top: true)];
  }
}

sealed class _Source() {
  bool contains(String table);
  String sql({required bool top});
}

final class _Table(final String name, final String text) extends _Source {
  @override
  bool contains(String table) => name.toLowerCase() == table.toLowerCase();

  @override
  String sql({required bool top}) => text;
}

final class _Join(
  final _Source from,
  final _Source to,
  final int? type,
  final String keyword,
  final List<String> on,
) extends _Source {
  @override
  bool contains(String table) => from.contains(table) || to.contains(table);

  @override
  String sql({required bool top}) {
    final condition = on.length > 1 ? '(${on.join(') AND (')})' : on.single;
    final text =
        '${from.sql(top: false)} $keyword ${to.sql(top: false)} ON $condition';
    return top ? text : '($text)';
  }
}

const _joinTypes = {1: 'INNER JOIN', 2: 'LEFT JOIN', 3: 'RIGHT JOIN'};

/// The Access SQL names of parameter types, by Jet column type code.
const _parameterTypes = {
  1: 'Bit',
  2: 'Byte',
  3: 'Short',
  4: 'Long',
  5: 'Currency',
  6: 'IEEESingle',
  7: 'IEEEDouble',
  8: 'DateTime',
  9: 'Binary',
  10: 'Text',
  11: 'LongBinary',
  12: 'LongText',
  15: 'Guid',
  16: 'Decimal',
};

String _alias(String? alias) =>
    alias == null ? '' : ' AS ${_maybeBracketed(alias)}';

/// A name with dots between its parts, each in brackets if it needs them.
String _qualified(String name) =>
    name.split('.').map(_maybeBracketed).join('.');

String _maybeBracketed(String name) =>
    RegExp(r'\W').hasMatch(name) ? _bracketed(name) : name;

String _bracketed(String name) =>
    name.length >= 2 && name.startsWith('[') && name.endsWith(']')
    ? name
    : '[$name]';
