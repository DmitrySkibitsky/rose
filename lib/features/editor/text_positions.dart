import '../../drivers/connection_profile.dart';
import '../../drivers/mariadb/mariadb_splitter.dart';
import '../../drivers/postgres/pg_splitter.dart';
import '../../drivers/sqlite/sql_splitter.dart';

export '../../drivers/statement_range.dart';

/// Line and column (both from 0) of character [offset] in [text].
({int line, int column}) positionAt(String text, int offset) {
  final clamped = offset.clamp(0, text.length);
  var line = 0;
  var lineStart = 0;
  for (var i = 0; i < clamped; i++) {
    if (text.codeUnitAt(i) == 0x0A) {
      line++;
      lineStart = i + 1;
    }
  }
  return (line: line, column: clamped - lineStart);
}

/// Character offset of [line] and [column] (both from 0) in [text].
int offsetAt(String text, int line, int column) {
  var offset = 0;
  for (var l = 0; l < line; l++) {
    final next = text.indexOf('\n', offset);
    if (next < 0) return text.length;
    offset = next + 1;
  }
  final end = text.indexOf('\n', offset);
  final lineLength = (end < 0 ? text.length : end) - offset;
  return offset + column.clamp(0, lineLength);
}

List<StatementRange> splitStatements(DriverKind driver, String sql) =>
    switch (driver) {
      DriverKind.sqlite => splitSqliteStatements(sql),
      DriverKind.postgres => splitPostgresStatements(sql),
      DriverKind.mariadb => splitMariaDbStatements(sql),
    };

/// The statement the caret at [offset] belongs to: the one it is in or
/// right after (on the line after its `;`), else the first one. Null when
/// the script has no statements.
StatementRange? statementAt(List<StatementRange> statements, int offset) {
  if (statements.isEmpty) return null;
  StatementRange? before;
  for (final s in statements) {
    if (offset >= s.start && offset <= s.end) return s;
    if (s.end <= offset) before = s;
  }
  return before ?? statements.first;
}
