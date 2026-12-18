import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';

import '../../drivers/connection_profile.dart';
import 'hint_index.dart';
import 'sql_hints.dart';
import 'statement_guide.dart';
import 'statement_marks.dart';
import 'text_positions.dart';

/// A name shown on an editor line: `column` is the place in the line's
/// text it goes before.
typedef LineHint = ({int column, String label});

/// The names the editor shows before pieces of its statements: the
/// columns values go into, the parameters literals are passed for
/// ([sqlHints]).
///
/// The editor's text has no room for them, and text put in its lines would
/// move every position the editor and its owner count. So the character
/// before a piece gets letter spacing as wide as its name
/// ([decorate], a [CodeLineSpanBuilder] step), and [InlineHintPainter]
/// draws the name into that space.
///
/// The lines are read around the one laid out, as on every key, within
/// [statementLinesNear]'s reach: the values of an INSERT whose column list
/// is farther above show no names.
class InlineHints(
  final DriverKind driver, {
  required final CodeLines Function() lines,

  /// The database's tables and routines; none gives only the names the
  /// statements spell out.
  final HintCatalog? catalog,

  /// Has the editor lay out its lines again.
  required final VoidCallback repaint,

  /// Off, no line has hints (`DbSettings.inlineHints`).
  var bool enabled = true,
}) {
  /// Lines worked out on each side of the one asked for: at most this
  /// many, and as many as [_span] characters hold.
  static const _around = 100;
  static const _span = 20000;

  /// The most text read at once, in characters: a window of long lines
  /// shows no hints rather than stall the frame.
  static const _mostText = 200000;

  /// Around the name, inside its box and outside it, in logical pixels.
  static const padding = 4.0;
  static const margin = 3.0;

  /// Rows of a long INSERT are read at most this far, in characters,
  /// above the lines asked for.
  static const _rowReach = 65536;

  /// Statements parsed, by their text: a key changes one of them.
  static const _parsedSize = 4000;
  final _parsed = <String, List<SqlHint>>{};

  late final _indexer = HintIndexer(
    driver,
    lines: lines,
    onIndex: (index) {
      final shown = _index?.inserts.isNotEmpty ?? false;
      _index = index;
      if (!shown && index.inserts.isEmpty) return;
      _codeLines = null;
      repaint();
    },
  );
  HintIndex? _index;
  Object? _seenLines;

  Object? _codeLines;
  int _first = 0;
  int _last = -1;
  Map<int, List<LineHint>> _byLine = const {};

  TextStyle? _style;
  final _labels = <String, TextPainter>{};

  /// The hints on [line], from 0.
  List<LineHint> at(int line) {
    if (!enabled) return const [];
    final lines = this.lines();
    if (!identical(lines, _seenLines)) {
      _seenLines = lines;
      _indexer.changed();
    }
    if (!identical(lines, _codeLines) || line < _first || line > _last) {
      _codeLines = lines;
      _work(lines, line);
    }
    return _byLine[line] ?? const [];
  }

  /// Turns the hints on or off.
  void enable(bool on) {
    if (on == enabled) return;
    enabled = on;
    refresh();
  }

  /// Works the hints out again: what [catalog] lacked has loaded, or they
  /// were turned on.
  void refresh() {
    _codeLines = null;
    _parsed.clear();
    repaint();
  }

  void _work(CodeLines lines, int line) {
    // By characters, not only lines: a window of long lines, as in a dump
    // of one INSERT a line, would pass [_mostText].
    final count = lines.length;
    _first = line;
    _last = line;
    for (
      var chars = 0;
      _first > 0 && line - _first < _around && chars < _span;
    ) {
      _first--;
      chars += lines[_first].length + 1;
    }
    for (
      var chars = 0;
      _last < count - 1 && _last - line < _around && chars < _span;
    ) {
      _last++;
      chars += lines[_last].length + 1;
    }
    _byLine = {};
    final near = textNear(lines, _first, _last);
    if (near == null || near.text.length > _mostText) return;
    final text = near.text;
    for (final (i, s) in splitStatements(driver, text).indexed) {
      // The window may begin inside a statement: only an INSERT the index
      // knows is read from a row of its own.
      if (i == 0 && near.first > 0) {
        _fromIndex(lines, near, s.end);
        continue;
      }
      final statement = text.substring(s.start, s.end);
      for (final hint in _parse(statement)) {
        _add(near, s.start + hint.offset, hint.label);
      }
    }
  }

  List<SqlHint> _parse(String statement) {
    if (_parsed.remove(statement) case final hints?) {
      // The most recently used last; the oldest goes first.
      return _parsed[statement] = hints;
    }
    final hints = sqlHints(statement, driver, catalog: catalog);
    _parsed[statement] = hints;
    if (_parsed.length > _parsedSize) _parsed.remove(_parsed.keys.first);
    return hints;
  }

  /// Adds the hint at [offset] of [near]'s text.
  void _add(NearText near, int offset, String label) {
    final index = near.lineOf(offset);
    final column = offset - near.starts[index - near.first];
    // The space goes after the character before the piece: one at the
    // start of its line has none.
    if (column <= 0) return;
    (_byLine[index] ??= []).add((column: column, label: label));
  }

  /// Hints of a long INSERT whose head is above [near], read from the last
  /// row the index has before the lines asked for, to [end] of [near]'s
  /// text or the last line asked for.
  void _fromIndex(CodeLines lines, NearText near, int end) {
    if (_last + 1 - near.first < near.starts.length) {
      end = math.min(end, near.starts[_last + 1 - near.first]);
    }
    final index = _index;
    // An index of other lines is of no use; one of the same lines with a
    // line edited is, where its row still begins as it did.
    if (index == null || index.lineCount != lines.length) return;
    final insert = index.at(near.first);
    if (insert == null || insert.firstLine >= near.first) return;
    final labels = insert.columns ?? catalog?.columnNames(insert.table);
    if (labels == null || labels.isEmpty) return;
    var k = insert.rowLines.length - 1;
    while (k >= 0 && insert.rowLines[k] > _first) {
      k--;
    }
    for (; k >= 0; k--) {
      final text = lines[insert.rowLines[k]].text;
      final column = insert.rowColumns[k];
      if (column < text.length && text.codeUnitAt(column) == 0x28) break;
    }
    if (k < 0) return;
    final line = insert.rowLines[k];
    final column = insert.rowColumns[k];
    if (line >= near.first) {
      final from = near.starts[line - near.first] + column;
      if (from >= end) return;
      for (final hint in rowHints(
        near.text.substring(from, end),
        driver,
        labels,
      )) {
        _add(near, from + hint.offset, hint.label);
      }
      return;
    }
    // The row begins above the text read: the lines between come first.
    final text = StringBuffer(lines[line].text.substring(column));
    final starts = [-column];
    for (var i = line + 1; i < near.first; i++) {
      text.write('\n');
      starts.add(text.length);
      text.write(lines[i].text);
      if (text.length > _rowReach) return;
    }
    text.write('\n');
    final shift = text.length;
    text.write(near.text.substring(0, end));
    final rows = NearText(line, text.toString(), [
      ...starts,
      for (final start in near.starts) start + shift,
    ]);
    for (final hint in rowHints(rows.text, driver, labels)) {
      _add(rows, hint.offset, hint.label);
    }
  }

  /// The name of a hint, laid out in the style [decorate] last gave it.
  TextPainter label(String text) => _labels[text] ??= TextPainter(
    text: TextSpan(text: text, style: _style),
    textDirection: .ltr,
  )..layout();

  /// [span] of line [index], with room before each of its values for the
  /// name of its column.
  TextSpan decorate(
    BuildContext context,
    int index,
    TextSpan span,
    TextStyle style,
  ) {
    final hints = at(index);
    if (hints.isEmpty) return span;
    final colors = Theme.of(context).colorScheme;
    final labelStyle = style.copyWith(
      fontSize: (style.fontSize ?? 14) * 0.85,
      color: colors.outline,
    );
    if (labelStyle != _style) {
      _style = labelStyle;
      _clearLabels();
    }
    return _spaced(span, {
      for (final hint in hints)
        hint.column - 1: label(hint.label).width + 2 * (padding + margin),
    });
  }

  void _clearLabels() {
    for (final painter in _labels.values) {
      painter.dispose();
    }
    _labels.clear();
  }

  void dispose() {
    _indexer.dispose();
    _clearLabels();
  }
}

/// [span] with letter spacing [gaps] after the characters at their keys.
TextSpan _spaced(TextSpan span, Map<int, double> gaps) {
  var at = 0;
  TextSpan walk(TextSpan s) {
    final text = s.text;
    List<InlineSpan>? pieces;
    if (text != null) {
      final from = at;
      at += text.length;
      final inside = [
        for (final g in gaps.keys)
          if (g >= from && g < at) g,
      ]..sort();
      if (inside.isNotEmpty) {
        pieces = [];
        var cut = from;
        for (final g in inside) {
          if (g > cut) {
            pieces.add(TextSpan(text: text.substring(cut - from, g - from)));
          }
          pieces.add(
            TextSpan(
              text: text[g - from],
              style: TextStyle(letterSpacing: gaps[g]),
            ),
          );
          cut = g + 1;
        }
        if (cut < at) pieces.add(TextSpan(text: text.substring(cut - from)));
      }
    }
    final children = s.children;
    var changed = pieces != null;
    final walked = <InlineSpan>[
      for (final child in children ?? const <InlineSpan>[])
        if (child is TextSpan) walk(child) else child,
    ];
    if (children != null) {
      for (final (i, child) in children.indexed) {
        if (!identical(child, walked[i])) changed = true;
      }
    }
    if (!changed) return s;
    return TextSpan(
      style: s.style,
      text: pieces == null ? text : null,
      children: [...?pieces, ...walked],
    );
  }

  return walk(span);
}

/// The names of [hints] in the space left for them, over the editor. The
/// text field starts where [gutter] ends.
class InlineHintPainter({
  required final EditorLines lines,
  required final InlineHints hints,
  required final GlobalKey gutter,
  required final Color fill,
}) extends CustomPainter {
  this : super(repaint: lines);

  @override
  void paint(Canvas canvas, Size size) {
    final left = gutter.currentContext?.size?.width;
    if (left == null) return;
    canvas.clipRect(Rect.fromLTRB(left, 0, size.width, size.height));
    final box = Paint()..color = fill;
    for (final p in lines.paragraphs) {
      for (final hint in hints.at(p.index)) {
        final rects = p.paragraph.getRangeRects(
          TextRange(start: hint.column - 1, end: hint.column),
        );
        if (rects.isEmpty) continue;
        final char = rects.last;
        final label = hints.label(hint.label);
        final right = left + p.offset.dx + char.right - InlineHints.margin;
        final width = label.width + 2 * InlineHints.padding;
        final top = p.top + char.top + (char.height - label.height) / 2;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(right - width, top - 1, width, label.height + 2),
            const Radius.circular(4),
          ),
          box,
        );
        label.paint(canvas, Offset(right - width + InlineHints.padding, top));
      }
    }
  }

  @override
  bool shouldRepaint(InlineHintPainter old) =>
      old.lines != lines ||
      old.hints != hints ||
      old.gutter != gutter ||
      old.fill != fill;
}
