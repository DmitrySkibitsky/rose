/// Where the rows of long INSERTs are, for the editor's hints far below an
/// INSERT's column list.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:re_editor/re_editor.dart';

import '../../drivers/connection_profile.dart';
import 'sql_hints.dart';
import 'sql_tokens.dart';

/// An INSERT longer than the editor reads around a line: its lines, from
/// 0, its target and column list ([insertHead]), and rows it reads from,
/// by the line and column each begins at.
final class const LongInsert({
  required final int firstLine,
  required final int lastLine,
  required final String table,
  required final List<String>? columns,
  required final Int32List rowLines,
  required final Int32List rowColumns,
});

/// The [LongInsert]s of a text of [lineCount] lines, by their first line.
final class const HintIndex(
  final int lineCount,
  final List<LongInsert> inserts,
) {
  /// The INSERT [line] is in, from 0; null when it is in none.
  LongInsert? at(int line) {
    var low = 0;
    var high = inserts.length - 1;
    while (low <= high) {
      final mid = (low + high) ~/ 2;
      final insert = inserts[mid];
      if (line < insert.firstLine) {
        high = mid - 1;
      } else if (line > insert.lastLine) {
        low = mid + 1;
      } else {
        return insert;
      }
    }
    return null;
  }
}

/// Statements at least this long, in characters, are indexed: shorter ones
/// are read whole around the lines laid out.
const _long = 16000;

/// Rows are kept about this many characters apart.
const _every = 8000;

/// Whether [text] from [start] to [end] is [word], in capitals, in any
/// case.
bool _isWord(String text, int start, int end, String word) {
  if (end - start != word.length) return false;
  for (var i = 0; i < word.length; i++) {
    if ((text.codeUnitAt(start + i) & ~0x20) != word.codeUnitAt(i)) {
      return false;
    }
  }
  return true;
}

enum _Part() {
  start,
  head,
  rows,
  rest,
}

/// A position in the text: its line, from 0, and column.
typedef _Position = (int line, int column);

/// Reads a text's tokens in order, piece by piece, and keeps its long
/// INSERTs. It keeps no string of the tokens but an INSERT's head: a
/// script of many megabytes leaves little garbage.
class _Reader(final DriverKind driver) {
  final inserts = <LongInsert>[];
  var _part = _Part.start;
  var _depth = 0;
  var _statement = 0;
  var _statementLine = 0;
  final _head = StringBuffer();
  ({String table, List<String>? columns})? _found;
  final _rowLines = <int>[];
  final _rowColumns = <int>[];
  var _lastRow = 0;

  /// A token of [text] from [start] to [stop]; [base] is where [text]
  /// begins in the whole text, [position] gives a place in [text] as a
  /// line and column.
  void token(
    SqlTokenKind kind,
    String text,
    int start,
    int stop,
    int base,
    _Position Function(int at) position,
  ) {
    if (kind case .space || .lineComment || .blockComment) return;
    final unit = text.codeUnitAt(start);
    final symbol = kind == .symbol && stop - start == 1;
    if (symbol && unit == 0x3B && _depth == 0) {
      end(base + stop, position(stop - 1).$1);
      return;
    }
    switch (_part) {
      case .start:
        _statement = base + start;
        _statementLine = position(start).$1;
        if (kind == .word &&
            (_isWord(text, start, stop, 'INSERT') ||
                _isWord(text, start, stop, 'REPLACE'))) {
          _part = .head;
          _head.write(text.substring(start, stop));
        } else {
          _part = .rest;
        }
      case .head:
        _head
          ..write(' ')
          ..write(text.substring(start, stop));
        if (_depth == 0 &&
            kind == .word &&
            (_isWord(text, start, stop, 'VALUES') ||
                _isWord(text, start, stop, 'VALUE'))) {
          _found = insertHead(_head.toString(), driver);
          _part = _found == null ? .rest : .rows;
        } else if (_head.length > _long) {
          // No column list is that long.
          _part = .rest;
        }
      case .rows:
        if (_depth == 0) {
          if (symbol && unit == 0x28) {
            if (_rowLines.isEmpty || base + start - _lastRow >= _every) {
              _lastRow = base + start;
              final (line, column) = position(start);
              _rowLines.add(line);
              _rowColumns.add(column);
            }
          } else if (!(symbol && unit == 0x2C)) {
            // ON DUPLICATE KEY, ON CONFLICT, RETURNING: the rows are over.
            _part = .rest;
          }
        }
      case .rest:
        break;
    }
    if (symbol && unit == 0x28) _depth++;
    if (symbol && unit == 0x29 && _depth > 0) _depth--;
  }

  /// The statement ends at [at] in the whole text, on [line].
  void end(int at, int line) {
    final found = _found;
    if (found != null && _rowLines.isNotEmpty && at - _statement >= _long) {
      inserts.add(
        LongInsert(
          firstLine: _statementLine,
          lastLine: line,
          table: found.table,
          columns: found.columns,
          rowLines: Int32List.fromList(_rowLines),
          rowColumns: Int32List.fromList(_rowColumns),
        ),
      );
    }
    _part = .start;
    _depth = 0;
    _head.clear();
    _found = null;
    _rowLines.clear();
    _rowColumns.clear();
  }
}

/// The line and column of [at] in a piece of text whose lines begin at
/// [starts], the first at [line] and [column].
_Position _place(List<int> starts, int line, int column, int at) {
  var low = 0;
  var high = starts.length - 1;
  while (low < high) {
    final mid = (low + high + 1) ~/ 2;
    if (starts[mid] <= at) {
      low = mid;
    } else {
      high = mid - 1;
    }
  }
  return (line + low, at - starts[low] + (low == 0 ? column : 0));
}

/// [HintIndex] of [text] at once.
HintIndex buildHintIndex(String text, DriverKind driver) {
  final starts = [0];
  for (var i = text.indexOf('\n'); i >= 0; i = text.indexOf('\n', i + 1)) {
    starts.add(i + 1);
  }
  final reader = _Reader(driver);
  _Position position(int at) => _place(starts, 0, 0, at);
  scanSql(
    text,
    driver,
    (kind, start, stop) => reader.token(kind, text, start, stop, 0, position),
  );
  reader.end(text.length, starts.length - 1);
  return HintIndex(starts.length, reader.inserts);
}

/// Builds the [HintIndex] of an editor's lines between frames, a slice of
/// [slice] at a time, once the text rests: the text is read a piece of
/// lines at a time, and the last tokens of a piece, which may go on in
/// the next, are read again with it. Neither the whole text nor a copy of
/// it is made: either would bring a collection of the heap, which holds
/// the script, and stop a frame.
class HintIndexer(
  final DriverKind driver, {
  required final CodeLines Function() lines,

  /// The index of the lines as they are now is ready.
  required final void Function(HintIndex index) onIndex,
}) {
  /// The time a slice takes at most.
  static const slice = Duration(milliseconds: 4);

  /// Time the text must rest before it is indexed.
  static const rest = Duration(milliseconds: 400);

  /// The text read at once, in characters.
  static const _piece = 1 << 14;

  Timer? _timer;
  Object? _indexing;
  bool _disposed = false;

  /// The text changed: indexes it again once it rests.
  void changed() {
    _timer?.cancel();
    _indexing = null;
    _timer = Timer(rest, _start);
  }

  void _start() {
    if (_disposed) return;
    final codeLines = lines();
    _indexing = codeLines;
    final count = codeLines.length;
    // Read segment by segment: indexing the lines walks the segments.
    final segments = codeLines.segments;
    var segment = 0;
    var inSegment = 0;
    var line = 0;
    var lastLength = 0;
    String next() {
      while (inSegment >= segments[segment].length) {
        segment++;
        inSegment = 0;
      }
      line++;
      final text = segments[segment][inSegment++].text;
      lastLength = text.length;
      return text;
    }

    final reader = _Reader(driver);
    // The tokens a piece ended with, read again with the next one.
    var tail = '';
    var tailLine = 0;
    var tailColumn = 0;
    var base = 0;
    void step() {
      if (_disposed || !identical(_indexing, codeLines)) return;
      final watch = Stopwatch()..start();
      while (watch.elapsed < slice) {
        final text = StringBuffer(tail);
        final starts = [0];
        for (
          var i = tail.indexOf('\n');
          i >= 0;
          i = tail.indexOf('\n', i + 1)
        ) {
          starts.add(i + 1);
        }
        var firstLine = tailLine;
        var firstColumn = tailColumn;
        if (tail.isEmpty) {
          // The piece begins with the newline after the line read last.
          firstLine = line == 0 ? 0 : line - 1;
          firstColumn = line == 0 ? 0 : lastLength;
        }
        while (line < count && text.length < _piece) {
          if (line > 0) {
            text.write('\n');
            starts.add(text.length);
          }
          text.write(next());
        }
        final last = line >= count;
        final piece = text.toString();
        _Position position(int at) =>
            _place(starts, firstLine, firstColumn, at);
        // Each token is read once the two after it have come, unless it
        // is among the last two of the text.
        final pending = <(SqlTokenKind, int, int)>[];
        scanSql(piece, driver, (kind, start, stop) {
          pending.add((kind, start, stop));
          if (pending.length > 2) {
            final (k, a, b) = pending.removeAt(0);
            reader.token(k, piece, a, b, base, position);
          }
        });
        if (last) {
          for (final (k, a, b) in pending) {
            reader.token(k, piece, a, b, base, position);
          }
          reader.end(base + piece.length, count - 1);
          onIndex(HintIndex(count, reader.inserts));
          return;
        }
        final from = pending.isEmpty ? piece.length : pending.first.$2;
        tail = piece.substring(from);
        (tailLine, tailColumn) = position(from);
        base += from;
      }
      Timer.run(step);
    }

    step();
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }
}
