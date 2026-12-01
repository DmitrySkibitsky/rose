import '../structure/table_structure.dart';

/// Reads SQLite's CREATE TABLE, CREATE INDEX and CREATE TRIGGER text, which
/// is all SQLite keeps of a definition: constraint names, check and
/// generated expressions, collations and AUTOINCREMENT are nowhere else.
///
/// Expressions and types are kept as the user wrote them, sliced from the
/// text.

enum _TokenKind { word, quoted, string, number, symbol }

class _Token {
  const _Token(this.kind, this.start, this.end, this.text);

  final _TokenKind kind;
  final int start;
  final int end;
  final String text;

  String get upper => kind == _TokenKind.word ? text.toUpperCase() : '';

  bool get isName => kind == _TokenKind.word || kind == _TokenKind.quoted;

  /// The name a word or a quoted identifier stands for.
  String get name {
    if (kind != _TokenKind.quoted && kind != _TokenKind.string) return text;
    final open = text[0];
    final close = open == '[' ? ']' : open;
    final inner = text.substring(1, text.length - 1);
    return open == '[' ? inner : inner.replaceAll('$close$close', close);
  }

  bool isSymbol(String s) => kind == _TokenKind.symbol && text == s;

  @override
  String toString() => text;
}

List<_Token> _tokenize(String sql) {
  final tokens = <_Token>[];
  var i = 0;
  bool isWordChar(int c) =>
      (c >= 0x30 && c <= 0x39) ||
      (c >= 0x41 && c <= 0x5A) ||
      (c >= 0x61 && c <= 0x7A) ||
      c == 0x5F ||
      c == 0x24 ||
      c > 0x7F;
  while (i < sql.length) {
    final c = sql.codeUnitAt(i);
    final ch = sql[i];
    if (ch.trim().isEmpty) {
      i++;
    } else if (sql.startsWith('--', i)) {
      final nl = sql.indexOf('\n', i);
      i = nl < 0 ? sql.length : nl + 1;
    } else if (sql.startsWith('/*', i)) {
      final close = sql.indexOf('*/', i + 2);
      i = close < 0 ? sql.length : close + 2;
    } else if (ch == "'" || ch == '"' || ch == '`' || ch == '[') {
      final close = ch == '[' ? ']' : ch;
      var j = i + 1;
      while (j < sql.length) {
        if (sql[j] == close) {
          if (close != ']' && j + 1 < sql.length && sql[j + 1] == close) {
            j += 2;
            continue;
          }
          break;
        }
        j++;
      }
      final end = j < sql.length ? j + 1 : sql.length;
      tokens.add(
        _Token(
          ch == "'" ? _TokenKind.string : _TokenKind.quoted,
          i,
          end,
          sql.substring(i, end),
        ),
      );
      i = end;
    } else if (c >= 0x30 && c <= 0x39 ||
        (ch == '.' &&
            i + 1 < sql.length &&
            sql.codeUnitAt(i + 1) >= 0x30 &&
            sql.codeUnitAt(i + 1) <= 0x39)) {
      var j = i + 1;
      while (j < sql.length &&
          (isWordChar(sql.codeUnitAt(j)) || sql[j] == '.')) {
        j++;
      }
      tokens.add(_Token(_TokenKind.number, i, j, sql.substring(i, j)));
      i = j;
    } else if (isWordChar(c)) {
      var j = i + 1;
      while (j < sql.length && isWordChar(sql.codeUnitAt(j))) {
        j++;
      }
      tokens.add(_Token(_TokenKind.word, i, j, sql.substring(i, j)));
      i = j;
    } else {
      tokens.add(_Token(_TokenKind.symbol, i, i + 1, ch));
      i++;
    }
  }
  return tokens;
}

/// A cursor over the tokens of one statement.
class _Reader {
  _Reader(this.sql) : tokens = _tokenize(sql);

  final String sql;
  final List<_Token> tokens;
  int at = 0;

  bool get done => at >= tokens.length;

  _Token? get peek => done ? null : tokens[at];

  _Token next() => tokens[at++];

  bool word(String upper) {
    if (peek?.upper == upper) {
      at++;
      return true;
    }
    return false;
  }

  bool symbol(String s) {
    if (peek?.isSymbol(s) ?? false) {
      at++;
      return true;
    }
    return false;
  }

  /// The index of the token that closes the parenthesis at [open].
  int closing(int open) {
    var depth = 0;
    for (var i = open; i < tokens.length; i++) {
      if (tokens[i].isSymbol('(')) depth++;
      if (tokens[i].isSymbol(')') && --depth == 0) return i;
    }
    return tokens.length - 1;
  }

  /// The text of the parenthesised group at the cursor, without its
  /// parentheses; the cursor moves past it.
  String group() {
    final open = at;
    final close = closing(open);
    at = close + 1;
    if (close <= open + 1) return '';
    return sql.substring(tokens[open + 1].start, tokens[close - 1].end).trim();
  }

  /// The text from token [from] to token [to], both included.
  String slice(int from, int to) =>
      from > to ? '' : sql.substring(tokens[from].start, tokens[to].end);

  /// Splits the group at the cursor into its comma-separated parts, as
  /// token ranges; the cursor moves past it.
  List<(int, int)> parts() {
    final open = at;
    final close = closing(open);
    at = close + 1;
    final out = <(int, int)>[];
    var start = open + 1;
    var depth = 0;
    for (var i = open + 1; i < close; i++) {
      final t = tokens[i];
      if (t.isSymbol('(')) depth++;
      if (t.isSymbol(')')) depth--;
      if (depth == 0 && t.isSymbol(',')) {
        out.add((start, i - 1));
        start = i + 1;
      }
    }
    if (start <= close - 1) out.add((start, close - 1));
    return out;
  }

  /// Skips a qualified name (`schema.name`) and returns its last part.
  String qualifiedName() {
    var name = next().name;
    while (symbol('.')) {
      name = next().name;
    }
    return name;
  }

  /// Skips `ON CONFLICT <resolution>`.
  void skipConflict() {
    if (peek?.upper == 'ON' &&
        at + 1 < tokens.length &&
        tokens[at + 1].upper == 'CONFLICT') {
      at += 3;
    }
  }
}

/// What a CREATE TABLE statement defines.
class SqliteTable {
  final columns = <ColumnDef>[];
  final keys = <KeyDef>[];
  final foreignKeys = <ForeignKeyDef>[];
  final checks = <CheckDef>[];
  String options = '';
}

const _columnConstraintWords = {
  'CONSTRAINT',
  'PRIMARY',
  'NOT',
  'NULL',
  'UNIQUE',
  'CHECK',
  'DEFAULT',
  'COLLATE',
  'REFERENCES',
  'GENERATED',
  'AS',
};

SqliteTable parseCreateTable(String sql) {
  final r = _Reader(sql);
  final table = SqliteTable();
  while (!r.done && !(r.peek!.isSymbol('('))) {
    r.next();
  }
  if (r.done) return table;
  final close = r.closing(r.at);
  final parts = r.parts();
  table.options = close + 1 < r.tokens.length
      ? sql
            .substring(r.tokens[close + 1].start)
            .trim()
            .replaceFirst(RegExp(r';\s*$'), '')
      : '';
  for (final (from, to) in parts) {
    final item = _Reader(r.slice(from, to));
    if (const {
      'CONSTRAINT',
      'PRIMARY',
      'UNIQUE',
      'CHECK',
      'FOREIGN',
    }.contains(item.peek?.upper)) {
      _tableConstraint(item, table);
    } else {
      _column(item, table);
    }
  }
  return table;
}

void _tableConstraint(_Reader r, SqliteTable table) {
  var name = '';
  if (r.word('CONSTRAINT')) name = r.next().name;
  if (r.word('PRIMARY')) {
    r.word('KEY');
    table.keys.add(
      KeyDef(name: name, primary: true, columns: _indexedColumns(r)),
    );
  } else if (r.word('UNIQUE')) {
    table.keys.add(KeyDef(name: name, columns: _indexedColumns(r)));
  } else if (r.word('CHECK')) {
    table.checks.add(CheckDef(name: name, expression: r.group()));
  } else if (r.word('FOREIGN')) {
    r.word('KEY');
    final columns = [for (final (from, _) in r.parts()) r.tokens[from].name];
    table.foreignKeys.add(_references(r, name, columns));
  }
}

/// The columns of a key's or an index's parenthesised list; an expression
/// is kept in parentheses.
List<String> _indexedColumns(_Reader r) => [
  for (final (from, to) in r.parts())
    if (r.tokens[from].isName &&
        (from == to ||
            const {
              'COLLATE',
              'ASC',
              'DESC',
            }.contains(r.tokens[from + 1].upper)))
      r.tokens[from].name
    else
      '(${r.slice(from, to)})',
];

ForeignKeyDef _references(_Reader r, String name, List<String> columns) {
  r.word('REFERENCES');
  final target = r.next().name;
  final targetColumns = r.peek?.isSymbol('(') ?? false
      ? [for (final (from, _) in r.parts()) r.tokens[from].name]
      : const <String>[];
  var onUpdate = ReferenceAction.noAction;
  var onDelete = ReferenceAction.noAction;
  while (!r.done) {
    if (r.word('ON')) {
      final event = r.next().upper;
      final words = [r.next().upper];
      if (words.first == 'SET' || words.first == 'NO') {
        words.add(r.next().upper);
      }
      final action = ReferenceAction.parse(words.join(' '));
      if (event == 'DELETE') onDelete = action;
      if (event == 'UPDATE') onUpdate = action;
    } else if (r.word('MATCH')) {
      r.next();
    } else {
      break;
    }
  }
  return ForeignKeyDef(
    name: name,
    columns: columns,
    targetTable: target,
    targetColumns: targetColumns,
    onUpdate: onUpdate,
    onDelete: onDelete,
  );
}

void _column(_Reader r, SqliteTable table) {
  if (r.done) return;
  final name = r.next().name;
  final typeStart = r.at;
  while (!r.done && !_columnConstraintWords.contains(r.peek!.upper)) {
    if (r.peek!.isSymbol('(')) {
      r.at = r.closing(r.at) + 1;
    } else {
      r.next();
    }
  }
  final type = r.slice(typeStart, r.at - 1).trim();
  var notNull = false;
  String? expression;
  var generation = ColumnGeneration.none;
  var autoIncrement = false;
  var collation = '';
  var constraint = '';
  while (!r.done) {
    if (r.word('CONSTRAINT')) {
      constraint = r.next().name;
      continue;
    }
    if (r.word('PRIMARY')) {
      r.word('KEY');
      if (!r.word('ASC')) r.word('DESC');
      r.skipConflict();
      if (r.word('AUTOINCREMENT')) autoIncrement = true;
      table.keys.add(KeyDef(name: constraint, primary: true, columns: [name]));
    } else if (r.word('NOT')) {
      r.word('NULL');
      r.skipConflict();
      notNull = true;
    } else if (r.word('NULL')) {
      r.skipConflict();
    } else if (r.word('UNIQUE')) {
      r.skipConflict();
      table.keys.add(KeyDef(name: constraint, columns: [name]));
    } else if (r.word('CHECK')) {
      table.checks.add(CheckDef(name: constraint, expression: r.group()));
    } else if (r.word('DEFAULT')) {
      if (r.peek?.isSymbol('(') ?? false) {
        expression = '(${r.group()})';
      } else if (r.peek case final sign?
          when sign.isSymbol('-') || sign.isSymbol('+')) {
        r.next();
        expression = '${sign.text}${r.next().text}';
      } else {
        expression = r.next().text;
      }
    } else if (r.word('COLLATE')) {
      collation = r.next().name;
    } else if (r.peek?.upper == 'REFERENCES') {
      table.foreignKeys.add(_references(r, constraint, [name]));
    } else if (r.word('GENERATED')) {
      r.word('ALWAYS');
    } else if (r.word('AS')) {
      expression = r.group();
      if (r.word('STORED')) {
        generation = ColumnGeneration.stored;
      } else {
        r.word('VIRTUAL');
        generation = ColumnGeneration.virtual;
      }
    } else {
      r.next();
    }
    constraint = '';
  }
  table.columns.add(
    ColumnDef(
      name: name,
      type: type,
      notNull: notNull,
      expression: expression,
      generation: generation,
      autoIncrement: autoIncrement,
      collation: collation,
    ),
  );
}

/// What a CREATE INDEX statement defines; null for other text.
IndexDef? parseCreateIndex(String sql) {
  final r = _Reader(sql);
  if (!r.word('CREATE')) return null;
  final unique = r.word('UNIQUE');
  if (!r.word('INDEX')) return null;
  if (r.word('IF')) {
    r.word('NOT');
    r.word('EXISTS');
  }
  final name = r.qualifiedName();
  r.word('ON');
  r.next();
  if (!(r.peek?.isSymbol('(') ?? false)) return null;
  return IndexDef(
    name: name,
    unique: unique,
    columns: _indexedColumns(r),
    definition: sql.trim().replaceFirst(RegExp(r';\s*$'), ''),
  );
}

/// What a CREATE TRIGGER statement defines; null for other text.
TriggerDef? parseCreateTrigger(String sql) {
  final r = _Reader(sql);
  if (!r.word('CREATE')) return null;
  if (!r.word('TEMP')) r.word('TEMPORARY');
  if (!r.word('TRIGGER')) return null;
  if (r.word('IF')) {
    r.word('NOT');
    r.word('EXISTS');
  }
  final name = r.qualifiedName();
  var timing = TriggerTiming.before;
  if (r.word('AFTER')) {
    timing = TriggerTiming.after;
  } else if (r.word('INSTEAD')) {
    r.word('OF');
  } else {
    r.word('BEFORE');
  }
  final event = switch (r.next().upper) {
    'DELETE' => TriggerEvent.delete,
    'UPDATE' => TriggerEvent.update,
    _ => TriggerEvent.insert,
  };
  while (!r.done && r.peek!.upper != 'ON') {
    r.next(); // UPDATE OF columns
  }
  r.word('ON');
  r.qualifiedName();
  if (r.word('FOR')) {
    r.word('EACH');
    r.word('ROW');
  }
  var condition = '';
  if (r.word('WHEN')) {
    final start = r.at;
    while (!r.done && r.peek!.upper != 'BEGIN') {
      r.next();
    }
    condition = r.slice(start, r.at - 1).trim();
  }
  final body = r.done
      ? ''
      : sql.substring(r.peek!.start).trim().replaceFirst(RegExp(r';\s*$'), '');
  return TriggerDef(
    name: name,
    timing: timing,
    events: {event},
    condition: condition,
    body: body,
    definition: sql.trim().replaceFirst(RegExp(r';\s*$'), ''),
  );
}
