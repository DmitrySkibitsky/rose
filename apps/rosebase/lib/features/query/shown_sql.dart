/// The start of [sql] a view shows: at most [limit] UTF-16 code units,
/// ending in `…` when cut. A script such as a dump runs as one query and is
/// kept whole, megabytes of it; highlighting and laying it out as text
/// would block the interface for minutes.
String shownSql(String sql, {int limit = shownSqlLimit}) {
  if (sql.length <= limit) return sql;
  // Never half a surrogate pair.
  final end = _isLead(sql.codeUnitAt(limit - 1)) ? limit - 1 : limit;
  return '${sql.substring(0, end)}…';
}

/// The most SQL a view shows whole, in UTF-16 code units.
const shownSqlLimit = 20000;

/// The most SQL a one-line view needs, in UTF-16 code units: more than a
/// line holds at any width.
const shownSqlLineLimit = 1000;

bool _isLead(int unit) => unit >= 0xD800 && unit <= 0xDBFF;
