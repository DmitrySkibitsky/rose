// CREATE TABLE and DROP TABLE in Access SQL, read into what the table
// creator writes (docs/architecture/008-access.md#table-definitions).

import '../database_connection.dart';
import 'jet_table.dart';
import 'jet_table_creator.dart';

/// A statement that changes the file's tables.
sealed class const AccessDdl();

final class const CreateTable(
  final String name,
  final List<JetNewColumn> columns,
  final List<JetNewIndex> indexes,
) extends AccessDdl;

final class const DropTable(final String name) extends AccessDdl;

/// A column added to table [table].
final class const AddColumn(final String table, final JetNewColumn column)
    extends AccessDdl;

/// An index added to table [table].
final class const CreateIndex(final String table, final JetNewIndex index)
    extends AccessDdl;

/// A make-table query: table [name] of [columns], with [rows] in it.
final class const MakeTable(
  final String name,
  final List<JetNewColumn> columns,
  final List<List<Object?>> rows,
) extends AccessDdl;

/// The table `SELECT … INTO name FROM …` makes, and the statement without
/// its INTO; null for any other statement.
({String table, String select})? makeTableOf(String sql) {
  final tokens = _tokens(sql);
  if (tokens.isEmpty || !tokens.first.isWord('SELECT')) return null;
  var depth = 0;
  for (var i = 1; i + 1 < tokens.length; i++) {
    final t = tokens[i];
    if (t.text == '(' && !t.quoted) depth++;
    if (t.text == ')' && !t.quoted) depth--;
    if (depth == 0 && t.isWord('FROM')) return null;
    if (depth == 0 && t.isWord('INTO')) {
      final name = tokens[i + 1];
      final end = i + 2 < tokens.length ? tokens[i + 2].start : sql.length;
      return (
        table: name.text,
        select: '${sql.substring(0, t.start)}${sql.substring(end)}',
      );
    }
  }
  return null;
}

/// Columns for [rows] of a query whose columns are [names], typed as
/// Access types a make-table query's: by the values (a whole number is a
/// LONG, or a DOUBLE past one; a date of the copy's text a DATETIME; text
/// up to 255 characters a TEXT(255), longer a MEMO; bytes a LONGBINARY;
/// a column of Nulls a TEXT(255)); names made unique as Access makes them.
List<JetNewColumn> makeTableColumns(
  List<String> names,
  List<List<Object?>> rows,
) {
  final taken = <String>{};
  final date = RegExp(r'^\d{4}-\d\d-\d\d( \d\d:\d\d:\d\d)?$');
  return [
    for (final (i, raw) in names.indexed)
      () {
        var name = raw.replaceAll(RegExp(r'[.!`\[\]]'), '_');
        if (name.isEmpty) name = 'Expr${1000 + i}';
        var unique = name;
        for (var n = 1; !taken.add(unique.toLowerCase()); n++) {
          unique = '$name$n';
        }
        final values = [
          for (final r in rows)
            if (r[i] != null) r[i],
        ];
        final JetColumnType type;
        var length = 0;
        if (values.isEmpty) {
          type = .text;
          length = 255;
        } else if (values.every((v) => v is int)) {
          type = values.every((v) => (v as int).bitLength < 32)
              ? .long
              : .double;
        } else if (values.every((v) => v is num)) {
          type = .double;
        } else if (values.every((v) => v is String && date.hasMatch(v))) {
          type = .dateTime;
        } else if (values.any((v) => v is List<int>)) {
          type = .ole;
        } else if (values.every((v) => '$v'.length <= 255)) {
          type = .text;
          length = 255;
        } else {
          type = .memo;
        }
        return JetNewColumn(name: unique, type: type, length: length);
      }(),
  ];
}

/// [sql] as a change to the file's tables; null when it is no such
/// statement. Throws [SqlException] for one it cannot write.
AccessDdl? parseAccessDdl(String sql) {
  final tokens = _tokens(sql);
  if (tokens.length < 3) return null;
  final first = tokens[0].upper;
  if (first != 'CREATE' && first != 'DROP' && first != 'ALTER') return null;
  final reader = _Reader(sql, tokens);
  return reader.statement();
}

/// Access SQL's names of types, with the Jet type each makes.
const _types = <String, JetColumnType>{
  'TEXT': .text, 'CHAR': .text, 'VARCHAR': .text, 'CHARACTER': .text, //
  'STRING': .text, 'ALPHANUMERIC': .text, 'NCHAR': .text,
  'NVARCHAR': .text, 'NATIONAL': .text,
  'MEMO': .memo, 'LONGTEXT': .memo, 'LONGCHAR': .memo, 'NOTE': .memo,
  'NTEXT': .memo,
  'BYTE': .byte, 'TINYINT': .byte, 'INTEGER1': .byte,
  'SHORT': .integer, 'SMALLINT': .integer, 'INTEGER2': .integer,
  'LONG': .long, 'INT': .long, 'INTEGER': .long, 'INTEGER4': .long,
  'COUNTER': .long, 'AUTOINCREMENT': .long,
  'SINGLE': .float, 'REAL': .float, 'FLOAT4': .float, 'IEEESINGLE': .float,
  'DOUBLE': .double, 'FLOAT': .double, 'FLOAT8': .double, 'NUMBER': .double,
  'IEEEDOUBLE': .double,
  'CURRENCY': .money, 'MONEY': .money,
  'DATETIME': .dateTime, 'DATE': .dateTime, 'TIME': .dateTime,
  'TIMESTAMP': .dateTime,
  'BIT': .boolean, 'YESNO': .boolean, 'LOGICAL': .boolean,
  'LOGICAL1': .boolean, 'BOOLEAN': .boolean,
  'GUID': .guid, 'UNIQUEIDENTIFIER': .guid,
  'DECIMAL': .numeric, 'NUMERIC': .numeric, 'DEC': .numeric,
  'BINARY': .binary, 'VARBINARY': .binary,
  'LONGBINARY': .ole, 'OLEOBJECT': .ole, 'GENERAL': .ole, 'IMAGE': .ole,
};

final class const _Token(
  final String text,
  final int start, {
  final bool quoted = false,
}) {
  String get upper => text.toUpperCase();
  bool isWord(String w) => !quoted && upper == w;
}

List<_Token> _tokens(String sql) {
  final out = <_Token>[];
  var i = 0;
  while (i < sql.length) {
    final c = sql[i];
    if (c.trim().isEmpty) {
      i++;
    } else if (c == "'") {
      // A string: one token, its quotes kept, '' inside it.
      var end = i + 1;
      while (true) {
        end = sql.indexOf("'", end);
        if (end < 0) throw SqlException('Unclosed string', offset: i);
        if (end + 1 < sql.length && sql[end + 1] == "'") {
          end += 2;
          continue;
        }
        break;
      }
      out.add(_Token(sql.substring(i, end + 1), i));
      i = end + 1;
    } else if (c == '[' || c == '`' || c == '"') {
      final close = c == '[' ? ']' : c;
      final end = sql.indexOf(close, i + 1);
      if (end < 0) throw SqlException('Unclosed name', offset: i);
      out.add(_Token(sql.substring(i + 1, end), i, quoted: true));
      i = end + 1;
    } else if (RegExp(r'[\w$]').hasMatch(c)) {
      final m = RegExp(r'[\w$]+').matchAsPrefix(sql, i)!;
      out.add(_Token(m[0]!, i));
      i = m.end;
    } else if (c == '-' && sql.startsWith('--', i)) {
      final end = sql.indexOf('\n', i);
      i = end < 0 ? sql.length : end;
    } else {
      out.add(_Token(c, i));
      i++;
    }
  }
  while (out.isNotEmpty && !out.last.quoted && out.last.text == ';') {
    out.removeLast();
  }
  return out;
}

class _Reader(final String sql, final List<_Token> tokens) {
  var _at = 0;

  _Token? get _peek => _at < tokens.length ? tokens[_at] : null;

  _Token _next() {
    if (_at >= tokens.length) {
      throw SqlException('Incomplete statement', offset: sql.length);
    }
    return tokens[_at++];
  }

  bool _accept(String word) {
    if (_peek?.isWord(word) ?? false) {
      _at++;
      return true;
    }
    return false;
  }

  void _expect(String word) {
    if (!_accept(word)) {
      final t = _peek;
      throw SqlException('Expected $word', offset: t?.start ?? sql.length);
    }
  }

  Never _unsupported(_Token t, String what) => throw SqlException(
    '$what is not written into an Access file here',
    offset: t.start,
  );

  String _name() {
    final t = _next();
    if (!t.quoted && !RegExp(r'^[\w$]+$').hasMatch(t.text)) {
      throw SqlException('Expected a name', offset: t.start);
    }
    return t.text;
  }

  int _number() {
    final t = _next();
    return int.tryParse(t.text) ??
        (throw SqlException('Expected a number', offset: t.start));
  }

  AccessDdl statement() {
    final verb = _next();
    final what = _next();
    if (verb.isWord('ALTER')) {
      if (!what.isWord('TABLE')) _unsupported(what, 'ALTER ${what.text}');
      final table = _name();
      final action = _next();
      if (!action.isWord('ADD')) {
        // Dropping or changing a column rewrites every row, which Access
        // does in a compact.
        _unsupported(action, 'ALTER TABLE … ${action.text}');
      }
      _accept('COLUMN');
      final indexes = <JetNewIndex>[];
      final column = _column(indexes);
      if (indexes.isNotEmpty) {
        _unsupported(action, 'A key or index with the new column');
      }
      _end();
      return AddColumn(table, column);
    }
    if (verb.isWord('DROP') && what.isWord('INDEX')) {
      // The indexes after it would change number, which relationships of
      // other tables name them by.
      _unsupported(what, 'Dropping an index');
    }
    if (what.isWord('INDEX') || what.isWord('UNIQUE')) {
      return _createIndex(unique: what.isWord('UNIQUE'));
    }
    if (what.isWord('VIEW') || what.isWord('PROCEDURE')) {
      _unsupported(what, 'A saved query');
    }
    if (!what.isWord('TABLE')) _unsupported(what, '${what.text} statement');
    if (verb.isWord('DROP')) {
      final name = _name();
      _end();
      return DropTable(name);
    }
    final name = _name();
    _expect('(');
    final columns = <JetNewColumn>[];
    final indexes = <JetNewIndex>[];
    do {
      final t = _peek;
      if (t != null &&
          (t.isWord('CONSTRAINT') ||
              t.isWord('PRIMARY') ||
              t.isWord('UNIQUE') ||
              t.isWord('FOREIGN'))) {
        indexes.add(_tableConstraint(indexes));
      } else {
        columns.add(_column(indexes));
      }
    } while (_accept(','));
    _expect(')');
    _end();
    return CreateTable(name, columns, indexes);
  }

  void _end() {
    if (_peek case final t?) {
      throw SqlException('Unexpected ${t.text}', offset: t.start);
    }
  }

  JetNewColumn _column(List<JetNewIndex> indexes) {
    final name = _name();
    final typeToken = _next();
    var typeName = typeToken.upper;
    if (typeName == 'NATIONAL') {
      if (_accept('CHARACTER') || _accept('CHAR')) _accept('VARYING');
      typeName = 'TEXT';
    } else if (typeName == 'CHARACTER' || typeName == 'BINARY') {
      _accept('VARYING');
    }
    final type =
        _types[typeName] ??
        (throw SqlException(
          'Access has no type ${typeToken.text}',
          offset: typeToken.start,
        ));
    final autoNumber = typeName == 'COUNTER' || typeName == 'AUTOINCREMENT';
    var length = switch (type) {
      .text || .binary => 255,
      _ => 0,
    };
    var precision = 18;
    var scale = 0;
    var required = false;
    String? defaultValue;
    if (_accept('(')) {
      final first = _number();
      if (type == .numeric) {
        precision = first;
        if (_accept(',')) scale = _number();
      } else if (!autoNumber) {
        length = first;
      } else if (_accept(',')) {
        _number();
      }
      _expect(')');
    }
    if (type == .text && (length < 1 || length > 255)) {
      throw SqlException(
        'A text column holds 1 to 255 characters',
        offset: typeToken.start,
      );
    }
    if (type == .numeric &&
        (precision < 1 || precision > 28 || scale > precision)) {
      throw SqlException(
        'Not a Decimal precision and scale',
        offset: typeToken.start,
      );
    }
    for (var t = _peek; t != null; t = _peek) {
      if (t.text == ',' || t.text == ')') break;
      _at++;
      String? constraint;
      var word = t;
      if (t.isWord('CONSTRAINT')) {
        constraint = _name();
        word = _next();
      }
      if (word.isWord('PRIMARY')) {
        _expect('KEY');
        indexes.add(
          JetNewIndex(
            name: constraint ?? 'PrimaryKey',
            columns: [(name, true)],
            primary: true,
          ),
        );
      } else if (word.isWord('UNIQUE')) {
        indexes.add(
          JetNewIndex(
            name: constraint ?? name,
            columns: [(name, true)],
            unique: true,
          ),
        );
      } else if (word.isWord('NULL')) {
        // Nulls are allowed anyway.
      } else if (word.isWord('NOT')) {
        _expect('NULL');
        required = true;
      } else if (word.isWord('DEFAULT')) {
        defaultValue = _defaultValue();
      } else if (word.isWord('REFERENCES')) {
        _unsupported(word, 'A relationship');
      } else if (word.isWord('WITH') || word.isWord('COMPRESSION')) {
        _accept('COMPRESSION');
        _accept('COMP');
      } else {
        throw SqlException('Unexpected ${word.text}', offset: word.start);
      }
    }
    return JetNewColumn(
      name: name,
      type: type,
      length: length,
      precision: precision,
      scale: scale,
      autoNumber: autoNumber,
      required: required,
      defaultValue: defaultValue,
    );
  }

  /// The expression after DEFAULT, as Access keeps it: up to the column's
  /// end or its next constraint, a string in double quotes.
  String _defaultValue() {
    final first = _at;
    var depth = 0;
    var end = sql.length;
    for (var t = _peek; t != null; t = _peek) {
      if (!t.quoted && t.text == '(') depth++;
      if (!t.quoted && t.text == ')') {
        if (depth == 0) {
          end = t.start;
          break;
        }
        depth--;
      }
      if (depth == 0 &&
          ((!t.quoted && t.text == ',') ||
              (_at > first &&
                  const [
                    'NOT', 'NULL', 'PRIMARY', 'UNIQUE', 'CONSTRAINT', //
                    'REFERENCES', 'WITH',
                  ].any(t.isWord)))) {
        end = t.start;
        break;
      }
      _at++;
    }
    if (_at == first) {
      throw SqlException('Expected a value', offset: end);
    }
    final text = sql.substring(tokens[first].start, end).trim();
    // Access writes a string in double quotes.
    if (text.length >= 2 && text.startsWith("'") && text.endsWith("'")) {
      final inner = text.substring(1, text.length - 1).replaceAll("''", "'");
      return '"${inner.replaceAll('"', '""')}"';
    }
    return text;
  }

  /// `CREATE (UNIQUE) INDEX name ON table (column ASC|DESC, …)`, perhaps
  /// `WITH PRIMARY`, `DISALLOW NULL` or `IGNORE NULL`.
  CreateIndex _createIndex({required bool unique}) {
    if (unique) _expect('INDEX');
    final name = _name();
    _expect('ON');
    final table = _name();
    _expect('(');
    final columns = <(String, bool)>[];
    do {
      final column = _name();
      var ascending = true;
      if (_accept('DESC')) {
        ascending = false;
      } else {
        _accept('ASC');
      }
      columns.add((column, ascending));
    } while (_accept(','));
    _expect(')');
    var primary = false;
    var required = false;
    var ignoresNulls = false;
    if (_accept('WITH')) {
      do {
        if (_accept('PRIMARY')) {
          primary = true;
        } else if (_accept('DISALLOW')) {
          _expect('NULL');
          required = true;
        } else if (_accept('IGNORE')) {
          _expect('NULL');
          ignoresNulls = true;
        } else {
          final t = _next();
          throw SqlException('Unexpected ${t.text}', offset: t.start);
        }
      } while (_peek != null);
    }
    _end();
    return CreateIndex(
      table,
      JetNewIndex(
        name: name,
        columns: columns,
        primary: primary,
        unique: unique,
        required: required,
        ignoresNulls: ignoresNulls,
      ),
    );
  }

  JetNewIndex _tableConstraint(List<JetNewIndex> indexes) {
    String? name;
    if (_accept('CONSTRAINT')) name = _name();
    final word = _next();
    if (word.isWord('FOREIGN')) _unsupported(word, 'A relationship');
    final primary = word.isWord('PRIMARY');
    if (primary) {
      _expect('KEY');
    } else if (!word.isWord('UNIQUE')) {
      throw SqlException('Unexpected ${word.text}', offset: word.start);
    }
    _expect('(');
    final columns = <(String, bool)>[];
    do {
      final column = _name();
      var ascending = true;
      if (_accept('DESC')) {
        ascending = false;
      } else {
        _accept('ASC');
      }
      columns.add((column, ascending));
    } while (_accept(','));
    _expect(')');
    return JetNewIndex(
      name: name ?? (primary ? 'PrimaryKey' : 'Index${indexes.length + 1}'),
      columns: columns,
      primary: primary,
      unique: !primary,
    );
  }
}
