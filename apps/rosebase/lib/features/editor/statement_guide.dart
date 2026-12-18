import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:re_editor/re_editor.dart';

import '../../drivers/connection_profile.dart';
import '../../drivers/sql_dialect.dart';
import '../../state/query_tab.dart';
import 'statement_marks.dart';
import 'text_positions.dart';

/// A statement by its lines in the editor, from 0: the line of its first
/// token and that of its last character.
typedef StatementLines = ({int first, int last});

/// How far around the lines asked for [statementLinesNear] reads, in
/// characters each way.
const _reach = 20000;

/// The statements that touch lines [from] to [to] of [lines]. Only the
/// lines around them are read, as on every scroll step and key: a statement
/// that starts more than [_reach] characters above is left out, as is one
/// the window begins inside of, since where it starts is unknown.
List<StatementLines> statementLinesNear(
  CodeLines lines,
  int from,
  int to,
  DriverKind driver,
) {
  final near = textNear(lines, from, to);
  if (near == null) return const [];
  final found = <StatementLines>[];
  for (final (i, s) in splitStatements(driver, near.text).indexed) {
    // The window may begin inside a statement: its first one is whole only
    // at the top of the text.
    if (i == 0 && near.first > 0) continue;
    final range = (
      first: near.lineOf(s.start),
      last: near.lineOf(math.max(s.start, s.end - 1)),
    );
    if (range.last < from || range.first > to) continue;
    found.add(range);
  }
  return found;
}

/// The text of lines [from] to [to] of [lines] and of those within [_reach]
/// characters of them: what is read around the lines in view, as on every
/// scroll step and key, since the whole text can be large. Null when
/// [lines] is empty.
NearText? textNear(CodeLines lines, int from, int to) {
  final count = lines.length;
  if (count == 0) return null;
  from = from.clamp(0, count - 1);
  to = to.clamp(from, count - 1);
  final near = _linesAround(lines, count, from, to);
  final text = StringBuffer();
  final starts = <int>[];
  for (final (i, line) in near.lines.indexed) {
    if (i > 0) text.write('\n');
    starts.add(text.length);
    text.write(line.text);
  }
  return NearText(near.first, text.toString(), starts);
}

/// Lines of an editor read together ([textNear]): [first] is the index of
/// the first, [starts] where each begins in [text].
final class const NearText(
  final int first,
  final String text,
  final List<int> starts,
) {
  /// The editor's line, from 0, of [offset] in [text].
  int lineOf(int offset) {
    var low = 0;
    var high = starts.length - 1;
    while (low < high) {
      final mid = (low + high + 1) ~/ 2;
      if (starts[mid] <= offset) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    return first + low;
  }
}

/// The lines [from] to [to] and those within [_reach] characters of them,
/// read segment by segment, and the index of the first.
({int first, List<CodeLine> lines}) _linesAround(
  CodeLines lines,
  int count,
  int from,
  int to,
) {
  // At most this many lines each way, whatever their length.
  const most = 1000;
  final all = <CodeLine>[];
  final start = math.max(0, from - most);
  final end = math.min(count - 1, to + most);
  var index = 0;
  for (final segment in lines.segments) {
    final next = index + segment.length;
    for (var i = math.max(start, index); i < next && i <= end; i++) {
      all.add(segment[i - index]);
    }
    if (next > end) break;
    index = next;
  }
  var first = from - start;
  for (var chars = 0; first > 0 && chars < _reach;) {
    first--;
    chars += all[first].length + 1;
  }
  var last = to - start;
  for (var chars = 0; last < all.length - 1 && chars < _reach;) {
    last++;
    chars += all[last].length + 1;
  }
  return (first: start + first, lines: all.sublist(first, last + 1));
}

/// The statements of an editor's lines in view and the one at its caret,
/// worked out again when the text, the caret or the lines in view change.
class StatementGuide(
  final CodeLineEditingController controller,
  final DriverKind driver,
) extends ChangeNotifier {
  this {
    controller.addListener(_changed);
  }

  Object? _codeLines;
  CodeLineSelection? _selection;
  (int, int)? _shown;

  List<StatementLines> _starts = const [];
  StatementLines? _current;

  /// The lines in view, from 0, as the editor last laid them out.
  set shown((int, int) lines) {
    if (lines == _shown) return;
    _shown = lines;
    _starts = statementLinesNear(
      controller.codeLines,
      lines.$1,
      lines.$2,
      driver,
    );
    notifyListeners();
  }

  /// The statements that start in or near the lines in view.
  List<StatementLines> get statements => _starts;

  /// The statement the caret is in, or after on its line; null when there
  /// is none.
  StatementLines? get current => _current ??= _currentAt();

  StatementLines? _currentAt() {
    final selection = controller.selection;
    final line = selection.extentIndex;
    final near = statementLinesNear(controller.codeLines, line, line, driver);
    StatementLines? before;
    for (final s in near) {
      if (line >= s.first && line <= s.last) return s;
      if (s.last < line) before = s;
    }
    return before;
  }

  void _changed() {
    final textChanged = !identical(controller.codeLines, _codeLines);
    final caretMoved = controller.selection != _selection;
    if (!textChanged && !caretMoved) return;
    _codeLines = controller.codeLines;
    _selection = controller.selection;
    _current = null;
    if (textChanged) {
      // Worked out again on the next layout, for the lines then in view.
      final shown = _shown;
      _shown = null;
      if (shown != null) {
        this.shown = shown;
        return;
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    controller.removeListener(_changed);
    super.dispose();
  }
}

/// Where the editor stands: the caret's line and column, and which of the
/// script's statements it is in, of how many, and what kind of statement
/// it is ([statementKind]).
typedef ScriptPosition = ({int index, int count, String kind});

/// [ScriptPosition] of the statement at [caret] in [sql]; reads the whole
/// script, so a large one is worked out in an isolate.
ScriptPosition scriptPosition(String sql, int caret, DriverKind driver) {
  final statements = splitStatements(driver, sql);
  final at = statementAt(statements, caret);
  if (at == null) return (index: 0, count: 0, kind: '');
  final kind = statementKind(sql.substring(at.start, at.end));
  return (
    index: statements.indexOf(at) + 1,
    count: statements.length,
    kind: kind,
  );
}

/// The column before the line numbers: a play mark on each statement's
/// first line, or the outcome of the statement when it ran.
class StatementGutterPainter({
  required final CodeIndicatorValueNotifier lines,
  required final StatementGuide guide,
  required final StatementMarksNotifier marks,
  required final Color run,
  required final Color idle,
  required final Color succeeded,
  required final Color failed,

  /// In logical pixels.
  required final double iconSize,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([lines, guide, marks]));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final paragraphs = lines.value?.paragraphs ?? const [];
    final current = guide.current;
    final starts = {for (final s in guide.statements) s.first};
    final outcomes = marks.marks.outcomes;
    for (final p in paragraphs) {
      final outcome = outcomes[p.index];
      if (outcome == null && !starts.contains(p.index)) continue;
      final inCurrent =
          current != null &&
          p.index >= current.first &&
          p.index <= current.last;
      final (icon, color) = switch (outcome) {
        StatementOutcome.succeeded => (Icons.check, succeeded),
        StatementOutcome.failed => (Icons.close, failed),
        null => (Icons.play_arrow, inCurrent ? run : idle),
      };
      final painter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            fontFamily: icon.fontFamily,
            package: icon.fontPackage,
            fontSize: iconSize,
            height: 1,
            color: color,
          ),
        ),
        textDirection: .ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(
          (size.width - painter.width) / 2,
          p.top + (p.preferredLineHeight - painter.height) / 2,
        ),
      );
      painter.dispose();
    }
  }

  @override
  bool shouldRepaint(StatementGutterPainter old) =>
      old.lines != lines ||
      old.guide != guide ||
      old.marks != marks ||
      old.run != run ||
      old.idle != idle ||
      old.succeeded != succeeded ||
      old.failed != failed ||
      old.iconSize != iconSize;
}

/// A bar beside the lines of the statement at the caret, between the line
/// numbers and the text.
class StatementBarPainter({
  required final CodeIndicatorValueNotifier lines,
  required final StatementGuide guide,
  required final Color color,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([lines, guide]));

  /// The bar's width, in logical pixels.
  static const width = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final current = guide.current;
    if (current == null) return;
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()..color = color;
    for (final p
        in lines.value?.paragraphs ?? const <CodeLineRenderParagraph>[]) {
      if (p.index < current.first || p.index > current.last) continue;
      canvas.drawRect(
        Rect.fromLTWH((size.width - width) / 2, p.top, width, p.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(StatementBarPainter old) =>
      old.lines != lines || old.guide != guide || old.color != color;
}

/// The statement at the caret, tinted over the text; the text field starts
/// where [gutter] ends.
class CurrentStatementPainter({
  required final EditorLines lines,
  required final StatementGuide guide,
  required final GlobalKey gutter,
  required final Color tint,
}) extends CustomPainter {
  this : super(repaint: Listenable.merge([lines, guide]));

  @override
  void paint(Canvas canvas, Size size) {
    final current = guide.current;
    final left = gutter.currentContext?.size?.width;
    if (current == null || left == null) return;
    canvas.clipRect(Rect.fromLTRB(left, 0, size.width, size.height));
    final paint = Paint()..color = tint;
    for (final p in lines.paragraphs) {
      if (p.index < current.first || p.index > current.last) continue;
      canvas.drawRect(Rect.fromLTRB(left, p.top, size.width, p.bottom), paint);
    }
  }

  @override
  bool shouldRepaint(CurrentStatementPainter old) =>
      old.lines != lines ||
      old.guide != guide ||
      old.gutter != gutter ||
      old.tint != tint;
}
