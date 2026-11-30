import 'dart:convert';

import 'table_data.dart';

/// File formats a result can be saved in.
enum ExportFormat {
  csv('csv'),
  tsv('tsv'),
  json('json'),
  sqlInserts('sql');

  const ExportFormat(this.extension);

  final String extension;
}

/// How SQL INSERT statements name their table and write values; the
/// connection's dialect provides both.
typedef InsertTarget = ({
  String table,
  String Function(String name) quoteIdentifier,
  String Function(String value) quoteLiteral,
});

/// Rows written between yields to the event loop, so a large export does
/// not freeze the window.
const _rowsPerSlice = 5000;

final _number = RegExp(r'^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?$');

/// Writes every row of [data] to [out] as [format]. [insert] is required
/// for [ExportFormat.sqlInserts].
///
/// Values are written as the grid shows them; NULL is an empty unquoted
/// field in CSV and TSV, so it reads back apart from an empty string.
Future<void> exportTable(
  TableData data,
  ExportFormat format,
  StringSink out, {
  InsertTarget? insert,
}) async {
  final columns = data.columns;
  String? value(int row, int column) =>
      data.isNull(row, column) ? null : data.format(row, column);

  switch (format) {
    case ExportFormat.csv || ExportFormat.tsv:
      final separator = format == ExportFormat.csv ? ',' : '\t';
      void line(Iterable<String?> fields) {
        out.writeln(
          fields
              .map((f) => f == null ? '' : _field(f, separator))
              .join(separator),
        );
      }

      line(columns.map((c) => c.name));
      await _rows(data, (r) {
        line([for (var c = 0; c < columns.length; c++) value(r, c)]);
      });
    case ExportFormat.json:
      final names = [for (final c in columns) jsonEncode(c.name)];
      out.write('[');
      await _rows(data, (r) {
        out
          ..write(r == 0 ? '\n  {' : ',\n  {')
          ..write(
            [
              for (var c = 0; c < columns.length; c++)
                '${names[c]}: ${_jsonValue(value(r, c), columns[c].kind)}',
            ].join(', '),
          )
          ..write('}');
      });
      out.writeln(data.rowCount == 0 ? ']' : '\n]');
    case ExportFormat.sqlInserts:
      final target = insert!;
      final prefix =
          'INSERT INTO ${target.table} '
          '(${columns.map((c) => target.quoteIdentifier(c.name)).join(', ')}) '
          'VALUES (';
      await _rows(data, (r) {
        out
          ..write(prefix)
          ..write(
            [
              for (var c = 0; c < columns.length; c++)
                switch (value(r, c)) {
                  null => 'NULL',
                  final v
                      when columns[c].kind.isNumeric && _number.hasMatch(v) =>
                    v,
                  final v => target.quoteLiteral(v),
                },
            ].join(', '),
          )
          ..writeln(');');
      });
  }
}

Future<void> _rows(TableData data, void Function(int row) write) async {
  for (var r = 0; r < data.rowCount; r++) {
    write(r);
    if (r % _rowsPerSlice == _rowsPerSlice - 1) {
      await Future<void>.delayed(Duration.zero);
    }
  }
}

/// A CSV or TSV field, quoted when it holds the separator, a quote or a
/// line break, or when it is empty (an empty unquoted field is NULL).
String _field(String value, String separator) {
  if (value.isEmpty ||
      value.contains(separator) ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}

String _jsonValue(String? value, ColumnKind kind) => switch (value) {
  null => 'null',
  final v when kind.isNumeric && _number.hasMatch(v) => v,
  'true' || 'false' when kind == ColumnKind.boolean => value,
  final v => jsonEncode(v),
};

/// What is wrong with CSV or TSV text [parseDelimited] cannot read.
enum DelimitedProblem { unclosedQuote, quoteInUnquotedField, textAfterQuote }

class DelimitedFormatException extends FormatException {
  DelimitedFormatException(this.problem, [String? source, int? offset])
    : super(problem.name, source, offset);

  final DelimitedProblem problem;
}

/// Rows read from CSV or TSV text: the header, then values with null for
/// an empty unquoted field.
typedef DelimitedRows = ({List<String> header, List<List<String?>> rows});

/// Parses CSV (or, with a tab [separator], TSV) as [exportTable] writes it:
/// quoted fields may hold separators, doubled quotes and line breaks. The
/// first line is the header. Throws [DelimitedFormatException] on a stray
/// quote.
DelimitedRows parseDelimited(String text, {String separator = ','}) {
  final sep = separator.codeUnitAt(0);
  const quote = 0x22, cr = 0x0D, lf = 0x0A;
  final lines = <List<String?>>[];
  var fields = <String?>[];
  var i = text.startsWith('﻿') ? 1 : 0;
  var lineStart = true;

  void endLine() {
    // A blank line, not a row with one NULL.
    if (fields.length != 1 || fields.first != null) lines.add(fields);
    fields = <String?>[];
    lineStart = true;
  }

  while (i < text.length) {
    String? field;
    if (text.codeUnitAt(i) == quote) {
      final out = StringBuffer();
      i++;
      while (true) {
        if (i >= text.length) {
          throw DelimitedFormatException(DelimitedProblem.unclosedQuote);
        }
        final c = text.codeUnitAt(i);
        if (c == quote) {
          if (i + 1 < text.length && text.codeUnitAt(i + 1) == quote) {
            out.writeCharCode(quote);
            i += 2;
            continue;
          }
          i++;
          break;
        }
        out.writeCharCode(c);
        i++;
      }
      field = out.toString();
    } else {
      final start = i;
      while (i < text.length) {
        final c = text.codeUnitAt(i);
        if (c == sep || c == cr || c == lf) break;
        if (c == quote) {
          throw DelimitedFormatException(
            DelimitedProblem.quoteInUnquotedField,
            text,
            i,
          );
        }
        i++;
      }
      field = i == start ? null : text.substring(start, i);
    }
    fields.add(field);
    lineStart = false;
    if (i >= text.length) break;
    final c = text.codeUnitAt(i);
    if (c == sep) {
      i++;
      if (i == text.length) fields.add(null);
    } else if (c == cr || c == lf) {
      i += c == cr && i + 1 < text.length && text.codeUnitAt(i + 1) == lf
          ? 2
          : 1;
      endLine();
    } else {
      throw DelimitedFormatException(DelimitedProblem.textAfterQuote, text, i);
    }
  }
  if (!lineStart) endLine();
  if (lines.isEmpty) return (header: const [], rows: const []);
  return (
    header: [for (final h in lines.first) h ?? ''],
    rows: lines.sublist(1),
  );
}
